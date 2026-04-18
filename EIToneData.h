#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

// ============================================================
// Framework interfaces
// ============================================================

// ToneKit (UI layer — loaded in Preferences)

@interface TKTonePickerController : NSObject
- (id)_loadRingtonesFromPlist;
- (id)_loadAlertTonesFromPlist;
- (void)_playToneWithIdentifier:(NSString *)identifier;
- (void)stopPlayingWithFadeOut:(BOOL)fadeOut;
- (BOOL)_behavesAsRingtonePicker;
@end

@interface TKTonePickerViewController : UIViewController
- (long long)alertType;
@end

@interface TKToneClassicsTableViewController : UIViewController
- (id)tonePickerTableViewControllerHelper;
@end

@interface TKPickerSelectableItem : NSObject
- (NSString *)text;
- (void)_setText:(NSString *)text;
@end

@interface TKTonePickerItem : TKPickerSelectableItem
@end

@interface TKToneClassicsPickerItem : NSObject
- (NSString *)name;
- (void)setName:(NSString *)name;
@end

// ToneLibrary (data layer — loaded system-wide)

@interface TLToneManager : NSObject
+ (instancetype)sharedToneManager;
- (NSString *)filePathForToneIdentifier:(NSString *)identifier;
- (NSString *)_filePathForToneIdentifier:(NSString *)identifier isValid:(BOOL *)valid;
- (BOOL)toneWithIdentifierIsValid:(NSString *)identifier;
- (BOOL)_toneWithIdentifierIsValid:(NSString *)identifier;
- (NSString *)nameForToneIdentifier:(NSString *)identifier;
- (NSString *)_localizedNameOfToneWithIdentifier:(NSString *)identifier;
- (NSString *)subtitleForToneIdentifier:(NSString *)identifier;
@end

@interface TLCapabilitiesManager : NSObject
+ (instancetype)sharedCapabilitiesManager;
- (BOOL)wantsModernDefaultRingtone;
@end

@interface TLVibrationManager : NSObject
+ (instancetype)sharedVibrationManager;
- (NSString *)_synchronizedVibrationIdentifierForToneIdentifier:(NSString *)identifier;
@end

@interface TLSystemSound : NSObject
- (instancetype)initWithSoundFileURL:(NSURL *)url soundID:(unsigned int)soundID requiresLongFormPlayback:(BOOL)longForm;
@end

@interface TLAlert : NSObject
- (NSString *)toneIdentifier;
@end

@interface TLAlertSystemSoundController : NSObject
+ (id)_soundForAlert:(id)alert toneIdentifierForDeemphasizingAlert:(id)toneId;
@end

// ============================================================
// Path configuration
// ============================================================

#ifdef EI_ROOTLESS
#define EI_BASE_DIR @"/var/jb/Library/EncoreInfinitum"
#else
#define EI_BASE_DIR @"/Library/EncoreInfinitum"
#endif
#define EI_RINGTONES_DIR  EI_BASE_DIR @"/Ringtones"
#define EI_ALERTTONES_DIR EI_BASE_DIR @"/AlertTones"
#define EI_VIBRATIONS_DIR EI_BASE_DIR @"/Vibrations"

// ============================================================
// Shared globals (defined in EIToneData.m)
// ============================================================

extern NSString *EICurrentPlayingToneIdentifier;
extern NSInteger EIInjectedRemixCount;

// ============================================================
// Tone data functions
// ============================================================

NSArray *EIRingtoneIdentifiers(void);
NSArray *ERRingtoneIdentifiers(void);
NSArray *EIAlertToneIdentifiers(void);

BOOL EIIsEncoreRemixTone(NSString *identifier);
BOOL EIIsEncoreInfinitumTone(NSString *identifier);
NSString *EILocalizedName(NSString *identifier);
NSString *EIFilePathForIdentifier(NSString *identifier);
