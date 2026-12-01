#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import <dlfcn.h>

typedef CFTypeRef (*MGCopyAnswerFunction)(CFStringRef);

void display_usage(char **argv) {
	fprintf(stderr, "Usage: %s [option]\n"
                    "  -n: device name\n"
                    "  -N: system name\n"
                    "  -V: system version\n"
                    "  -m: localized model\n"
                    "  -u: device UDID\n"
                    "  -o: orientation\n"
                    "  -l: battery level\n"
                    "  -s: battery state\n"
                    "  -p: proximity sensor\n"
                    "  -e: multitasking support\n"
                    "  -h: This help message\n"
                    , argv[0]);
}

int main(int argc, char **argv, char **envp) {
	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	UIDevice *aDevice = [UIDevice currentDevice];

	if (argc == 1) {
		display_usage(argv);
		goto clean;
	}

	int ch;
	while ((ch = getopt(argc, argv, "nNVmMuolspeh")) != -1) {
		switch (ch) {
			case 'n':
				printf("%s\\n", [[aDevice name] UTF8String]);
				break;
			case 'N':
				printf("%s\\n", [[aDevice systemName] UTF8String]);
				break;
			case 'V':
				printf("%s\\n", [[aDevice systemVersion] UTF8String]);
				break;
			case 'm':
				printf("%s\\n", [[aDevice localizedModel] UTF8String]);
				break;
			case 'M':
				printf("%s\\n", [[aDevice model] UTF8String]);
				break;
			case 'u': {
				// Retrieve the hardware UDID through MobileGestalt.
				void *mobileGestalt = dlopen(
					"/System/Library/PrivateFrameworks/MobileGestalt.framework/MobileGestalt",
					RTLD_LAZY
				);
				if (mobileGestalt == NULL) {
					fprintf(stderr, "sbdevice: unable to load MobileGestalt\\n");
					break;
				}

				MGCopyAnswerFunction copyAnswer =
					(MGCopyAnswerFunction)dlsym(mobileGestalt, "MGCopyAnswer");
				if (copyAnswer == NULL) {
					fprintf(stderr, "sbdevice: MGCopyAnswer is unavailable\\n");
					dlclose(mobileGestalt);
					break;
				}

				CFTypeRef answer = copyAnswer(CFSTR("UniqueDeviceID"));
				if (answer != NULL && CFGetTypeID(answer) == CFStringGetTypeID()) {
					char udid[256];
					if (CFStringGetCString((CFStringRef)answer, udid,
					                       sizeof(udid), kCFStringEncodingUTF8)) {
						printf("%s\\n", udid);
					} else {
						fprintf(stderr, "sbdevice: unable to encode UDID\\n");
					}
				} else {
					fprintf(stderr, "sbdevice: MobileGestalt returned no UDID\\n");
				}

				if (answer != NULL)
					CFRelease(answer);
				dlclose(mobileGestalt);
				break;
			}
			case 'o':
				[aDevice beginGeneratingDeviceOrientationNotifications];
				switch ([aDevice orientation]) {
					case UIDeviceOrientationPortrait: printf("Portrait\\n"); break;
					case UIDeviceOrientationPortraitUpsideDown: printf("PortraitUpsideDown\\n"); break;
					case UIDeviceOrientationLandscapeLeft: printf("LandscapeLeft\\n"); break;
					case UIDeviceOrientationLandscapeRight: printf("LandscapeRight\\n"); break;
					case UIDeviceOrientationFaceUp: printf("FaceUp\\n"); break;
					case UIDeviceOrientationFaceDown: printf("FaceDown\\n"); break;
					case UIDeviceOrientationUnknown:
					default: printf("Unknown\\n"); break;
				}
				[aDevice endGeneratingDeviceOrientationNotifications];
				break;
			case 'l':
				[aDevice setBatteryMonitoringEnabled:YES];
				printf("%.4f\\n", (float)[aDevice batteryLevel]);
				[aDevice setBatteryMonitoringEnabled:NO];
				break;
			case 's':
				[aDevice setBatteryMonitoringEnabled:YES];
				switch ([aDevice batteryState]) {
					case UIDeviceBatteryStateFull: printf("Full\\n"); break;
					case UIDeviceBatteryStateCharging: printf("Charging\\n"); break;
					case UIDeviceBatteryStateUnplugged: printf("Unplugged\\n"); break;
					case UIDeviceBatteryStateUnknown:
					default: printf("Unknown\\n"); break;
				}
				[aDevice setBatteryMonitoringEnabled:NO];
				break;
			case 'p':
				aDevice.proximityMonitoringEnabled = YES;
				if (aDevice.proximityMonitoringEnabled == YES) {
					printf("%s\\n", [aDevice proximityState] ? "YES" : "NO");
					aDevice.proximityMonitoringEnabled = NO;
				} else {
					printf("UNAVAILABLE\\n");
				}
				break;
			case 'e':
				printf("%s\\n", aDevice.multitaskingSupported ? "YES" : "NO");
				break;
			case 'h':
			default:
				display_usage(argv);
				goto clean;
		}
	}

clean:
	argc -= optind;
	argv += optind;
	[pool drain];
	return 0;
}

// vim:ft=objc
