#import <UIKit/UIKit.h>

static NSString *const kAuthlyXBase = @"https://api.authlyx.dev";
static NSString *const kAuthlyXInitPath = @"/v3/initialize";
static NSString *const kAuthlyXSignInPath = @"/v3/YOUR_SIGNIN_ENDPOINT"; // Sign-in doc ka exact path daalna hai
static NSString *const kAppKey = @"my-ipa_b696b49f3dd61d2d4d67ae36e6ff7d605cf2f0fddfdb837a";
static NSString *const kAppVersion = @"1.0.0";

static void postJSON(NSString *path, NSDictionary *payload, void (^done)(NSDictionary *json, NSError *err)) {
    NSURL *url = [NSURL URLWithString:[kAuthlyXBase stringByAppendingString:path]];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    req.HTTPMethod = @"POST";
    [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    req.HTTPBody = [NSJSONSerialization dataWithJSONObject:payload options:0 error:nil];

    [[[NSURLSession sharedSession] dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *res, NSError *err) {
        if (err || !data) {
            done(nil, err);
            return;
        }
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        done(json, nil);
    }] resume];
}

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

            NSDictionary *initBody = @{@"appKey": kAppKey, @"version": kAppVersion};
            postJSON(kAuthlyXInitPath, initBody, ^(NSDictionary *initJson, NSError *err) {
                if (err || ![initJson[@"success"] boolValue]) {
                    showAuthPopup();
                    return;
                }
                NSDictionary *authBody = @{
                    @"appKey": kAppKey,
                    @"version": kAppVersion,
                    @"key": key,
                    @"hwid": hwid
                };
                postJSON(kAuthlyXSignInPath, authBody, ^(NSDictionary *json, NSError *err2) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        BOOL ok = !err2 && [json[@"success"] boolValue];
                        if (!ok) {
                            showAuthPopup();
                        }
                    });
                });
            });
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
