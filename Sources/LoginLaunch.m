#import "LoginLaunch.h"
#import <AppKit/AppKit.h>
#import <errno.h>
#import <signal.h>
#import <string.h>
#import <sys/stat.h>
#import <unistd.h>

NSString *const RDLaunchAgentLabel = @"com.cheng.Aspectra";
static NSString *const RDLaunchAgentErrorDomain = @"Aspectra.LaunchAgent";

static NSError *RDLaunchAgentError(NSInteger code, NSString *description, NSString *path) {
  NSMutableDictionary *info = [NSMutableDictionary dictionaryWithObject:description forKey:NSLocalizedDescriptionKey];
  if (path) info[NSFilePathErrorKey] = path;
  return [NSError errorWithDomain:RDLaunchAgentErrorDomain code:code userInfo:info];
}

static BOOL RDPathHasDirectoryPrefix(NSString *path, NSString *directory) {
  NSString *prefix = [directory hasSuffix:@"/"] ? directory : [directory stringByAppendingString:@"/"];
  NSURL *url = [NSURL fileURLWithPath:path isDirectory:YES];
  NSNumber *caseSensitive = nil;
  if ([url getResourceValue:&caseSensitive forKey:NSURLVolumeSupportsCaseSensitiveNamesKey error:nil] && caseSensitive) {
    return caseSensitive.boolValue ? [path hasPrefix:prefix] : [path rangeOfString:prefix options:NSCaseInsensitiveSearch].location == 0;
  }
  return [path rangeOfString:prefix options:NSCaseInsensitiveSearch].location == 0;
}

BOOL RDIsInstalledApplication(void) {
  NSString *path = [[[[NSBundle mainBundle] bundlePath] stringByResolvingSymlinksInPath] stringByStandardizingPath];
  NSString *userApplications = [[[NSHomeDirectory() stringByAppendingPathComponent:@"Applications"] stringByResolvingSymlinksInPath] stringByStandardizingPath];
  return RDPathHasDirectoryPrefix(path, @"/Applications") ||
         RDPathHasDirectoryPrefix(path, userApplications);
}

NSString *RDLaunchAgentPath(void) {
  NSString *directory = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/LaunchAgents"];
  return [directory stringByAppendingPathComponent:[RDLaunchAgentLabel stringByAppendingString:@".plist"]];
}

BOOL RDEnsureLaunchAgent(NSError **error) {
  if (!RDIsInstalledApplication()) return YES;

  NSString *path = RDLaunchAgentPath();
  NSString *directory = [path stringByDeletingLastPathComponent];
  NSFileManager *fileManager = [NSFileManager defaultManager];
  if (![fileManager createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:error]) {
    return NO;
  }

  NSString *executable = [[NSBundle mainBundle] executablePath];
  NSDictionary *required = @{
    @"Label": RDLaunchAgentLabel,
    @"AssociatedBundleIdentifiers": @[RDLaunchAgentLabel],
    @"ProgramArguments": @[executable],
    @"RunAtLoad": @YES,
    @"Disabled": @NO,
    @"KeepAlive": @{@"SuccessfulExit": @NO},
    @"ProcessType": @"Interactive",
    @"LimitLoadToSessionType": @"Aqua",
  };

  // Preserve only a small set of optional keys that cannot redirect execution.
  NSDictionary *optionalTypes = @{
    @"StandardOutPath": [NSString class],
    @"StandardErrorPath": [NSString class],
    @"EnvironmentVariables": [NSDictionary class],
    @"WorkingDirectory": [NSString class],
    @"ExitTimeOut": [NSNumber class],
    @"ThrottleInterval": [NSNumber class],
  };

  BOOL fileExists = [fileManager fileExistsAtPath:path];
  NSDictionary *existing = fileExists ? [NSDictionary dictionaryWithContentsOfFile:path] : nil;
  NSMutableDictionary *canonical = [NSMutableDictionary dictionary];
  for (NSString *key in optionalTypes) {
    id value = existing[key];
    if ([value isKindOfClass:optionalTypes[key]]) canonical[key] = value;
  }
  [canonical addEntriesFromDictionary:required];

  if (fileExists && [existing isEqualToDictionary:canonical]) return YES;

  // Do not bootstrap here: the current process is already running. launchd
  // will load the agent at the next login without creating a duplicate app.
  if (![canonical writeToFile:path atomically:YES]) {
    if (error) {
      *error = RDLaunchAgentError(1, [NSString stringWithFormat:@"Unable to write LaunchAgent plist at %@", path], path);
    }
    return NO;
  }
  return YES;
}

BOOL RDRemoveLaunchAgent(NSError **error) {
  NSString *path = RDLaunchAgentPath();
  struct stat info;
  if (lstat(path.fileSystemRepresentation, &info) != 0) {
    if (errno == ENOENT) return YES;
    if (error) {
      *error = RDLaunchAgentError(2, [NSString stringWithFormat:@"Unable to inspect LaunchAgent at %@: %s", path, strerror(errno)], path);
    }
    return NO;
  }
  if (!S_ISREG(info.st_mode) && !S_ISLNK(info.st_mode)) {
    if (error) {
      *error = RDLaunchAgentError(3, [NSString stringWithFormat:@"Refusing to remove unexpected non-file LaunchAgent path: %@", path], path);
    }
    return NO;
  }
  return [[NSFileManager defaultManager] removeItemAtPath:path error:error];
}

static BOOL RDWaitForTask(NSTask *task, NSError **error) {
  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
  while (task.isRunning && [deadline timeIntervalSinceNow] > 0.0) {
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
  }
  if (!task.isRunning) return YES;

  @try { [task terminate]; } @catch (__unused NSException *exception) { }
  NSDate *terminateDeadline = [NSDate dateWithTimeIntervalSinceNow:1.0];
  while (task.isRunning && [terminateDeadline timeIntervalSinceNow] > 0.0) {
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
  }
  if (task.isRunning && task.processIdentifier > 0) kill(task.processIdentifier, SIGKILL);
  NSDate *killDeadline = [NSDate dateWithTimeIntervalSinceNow:1.0];
  while (task.isRunning && [killDeadline timeIntervalSinceNow] > 0.0) {
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
  }
  if (error) {
    *error = RDLaunchAgentError(4, [NSString stringWithFormat:@"Timed out waiting for %@", task.executableURL.path], nil);
  }
  return NO;
}

static BOOL RDLaunchAndWait(NSTask *task, NSError **error) {
  if (![task launchAndReturnError:error]) return NO;
  return RDWaitForTask(task, error);
}

static NSString *RDTextFromPipe(NSPipe *pipe) {
  NSData *data = [[pipe fileHandleForReading] readDataToEndOfFile];
  return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
}

BOOL RDBootoutLaunchAgent(NSError **error) {
  NSString *service = [NSString stringWithFormat:@"gui/%u/%@", getuid(), RDLaunchAgentLabel];
  NSPipe *checkOutput = [NSPipe pipe];
  NSPipe *checkError = [NSPipe pipe];
  NSTask *check = [NSTask new];
  check.executableURL = [NSURL fileURLWithPath:@"/bin/launchctl"];
  check.arguments = @[@"print", service];
  check.standardOutput = checkOutput;
  check.standardError = checkError;
  if (!RDLaunchAndWait(check, error)) return NO;
  if (check.terminationStatus != 0) {
    NSString *message = RDTextFromPipe(checkError);
    NSString *lower = message.lowercaseString;
    if ([lower containsString:@"could not find service"] ||
        [lower containsString:@"no such service"] ||
        [lower containsString:@"not found"]) {
      return YES; // No loaded service needs stopping.
    }
    if (error) {
      *error = RDLaunchAgentError(6, [NSString stringWithFormat:@"launchctl print %@ exited with status %d: %@", service, check.terminationStatus, message], nil);
    }
    return NO;
  }

  NSPipe *taskOutput = [NSPipe pipe];
  NSPipe *taskError = [NSPipe pipe];
  NSTask *task = [NSTask new];
  task.executableURL = [NSURL fileURLWithPath:@"/bin/launchctl"];
  task.arguments = @[@"bootout", service];
  task.standardOutput = taskOutput;
  task.standardError = taskError;
  if (!RDLaunchAndWait(task, error)) return NO;
  if (task.terminationStatus != 0) {
    if (error) {
      NSString *message = RDTextFromPipe(taskError);
      *error = RDLaunchAgentError(5, [NSString stringWithFormat:@"launchctl bootout %@ exited with status %d: %@", service, task.terminationStatus, message], nil);
    }
    return NO;
  }
  return YES;
}
