#import <UIKit/UIKit.h>

static void showAuthPopup(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *window = nil;
        for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if (scene.activationState == UISceneActivationStateForegroundActive) {
                window = scene.windows.firstObject;
                break;
            }
        }
        UIViewController *vc = window.rootViewController;
        if (!vc) return;

        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"License Required"
                                                                       message:@"Enter your AuthlyX key"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
            tf.placeholder = @"KEY-XXXX";
        }];

        [alert addAction:[UIAlertAction actionWithTitle:@"Verify" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            NSString *key = alert.textFields.firstObject.text ?: @"";
            NSString *hwid = [[[UIDevice currentDevice] identifierForVendor] UUIDString] ?: @"unknown";

            NSURL *url = [NSURL URLWithString:@"YOUR_AUTHLYX_API_URL"];
            NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
            req.HTTPMethod = @"POST";
            [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];

            NSDictionary *body = @{@"key": key, @"hwid": hwid};
            req.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];

            [[[NSURLSession sharedSession] dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *res, NSError *err) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (err || !data) {
                        showAuthPopup();
                        return;
                    }
                    NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
                    BOOL ok = [json[@"success"] boolValue] || [json[@"valid"] boolValue];
                    if (!ok) {
                        showAuthPopup();
                    }
                });
            }] resume];
        }]];

        [vc presentViewController:alert animated:YES completion:nil];
    });
}

__attribute__((constructor))
static void initAuth(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        showAuthPopup();
    });
}