#import <Foundation/Foundation.h>

extern NSString *const RDLaunchAgentLabel;

BOOL RDIsInstalledApplication(void);
NSString *RDLaunchAgentPath(void);
BOOL RDEnsureLaunchAgent(NSError **error);
BOOL RDRemoveLaunchAgent(NSError **error);
BOOL RDBootoutLaunchAgent(NSError **error);
