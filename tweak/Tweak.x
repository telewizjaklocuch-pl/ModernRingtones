#import <Foundation/Foundation.h>

// ============================================================
// Interface declarations
// ============================================================

@interface TKTonePickerController : NSObject
- (id)_loadRingtonesFromPlist;
- (id)_loadAlertTonesFromPlist;
- (void)_playToneWithIdentifier:(NSString *)identifier;
- (void)stopPlayingWithFadeOut:(BOOL)fadeOut;
@end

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
- (BOOL)hasSynchronizedVibrationsCapability;
- (BOOL)hasSynchronizedEmbeddedVibrationsCapability;
@end

@interface TLVibrationManager : NSObject
+ (instancetype)sharedVibrationManager;
- (NSString *)_synchronizedVibrationIdentifierForToneIdentifier:(NSString *)identifier;
@end

@interface TLSystemSound : NSObject
- (instancetype)initWithSoundFileURL:(NSURL *)url soundID:(unsigned int)soundID requiresLongFormPlayback:(BOOL)longForm;
- (NSURL *)soundFileURL;
- (unsigned int)soundID;
@end

@interface TLAlert : NSObject
- (NSString *)toneIdentifier;
- (NSString *)vibrationIdentifier;
@end

@interface TLAlertSystemSoundController : NSObject
+ (id)_soundForAlert:(id)alert toneIdentifierForDeemphasizingAlert:(id)toneId;
@end

// ============================================================
// Path configuration
// ============================================================

// EI files live outside /Library/Ringtones/ to prevent iOS auto-discovery duplicates
#ifdef EI_ROOTLESS
#define EI_BASE_DIR @"/var/jb/Library/EncoreInfinitum"
#else
#define EI_BASE_DIR @"/Library/EncoreInfinitum"
#endif
#define EI_RINGTONES_DIR EI_BASE_DIR @"/Ringtones"
#define EI_ALERTTONES_DIR EI_BASE_DIR @"/AlertTones"
#define EI_VIBRATIONS_DIR EI_BASE_DIR @"/Vibrations"

// ============================================================
// EI ringtone identifiers (system: prefix, matching iOS 18 plist)
// ============================================================

static NSArray *_eiRingtoneIds = nil;
static NSArray *eiRingtoneIdentifiers(void) {
    if (!_eiRingtoneIds) {
        _eiRingtoneIds = @[
            @"system:Arpeggio", @"system:Breaking", @"system:Canopy",
            @"system:Chalet", @"system:Chirp", @"system:Daybreak",
            @"system:Departure", @"system:Dollop", @"system:Journey",
            @"system:Kettle", @"system:Mercury", @"system:Milky Way",
            @"system:Quad", @"system:Radial", @"system:Scavenger",
            @"system:Seedling", @"system:Shelter", @"system:Sprinkles",
            @"system:Steps", @"system:Storytime", @"system:Tease",
            @"system:Tilt", @"system:Unfold", @"system:Valley",
        ];
    }
    return _eiRingtoneIds;
}

// ============================================================
// EI Remix ringtone identifiers (iOS 26 EncoreRemix)
// ============================================================

static NSArray *_erRingtoneIds = nil;
static NSArray *erRingtoneIdentifiers(void) {
    if (!_erRingtoneIds) {
        _erRingtoneIds = @[
            @"system:Buoyant", @"system:Dreamer", @"system:Little Bird",
            @"system:Pond", @"system:Pop", @"system:Reflected",
            @"system:Surge",
        ];
    }
    return _erRingtoneIds;
}

static NSDictionary *_erNameMap = nil;
static NSDictionary *erNameMap(void) {
    if (!_erNameMap) {
        _erNameMap = @{
            @"system:Buoyant":    @"Buoyant",
            @"system:Dreamer":    @"Dreamer",
            @"system:Little Bird":@"Little Bird",
            @"system:Pond":       @"Pond",
            @"system:Pop":        @"Pop",
            @"system:Reflected":  @"Reflected",
            @"system:Surge":      @"Surge",
        };
    }
    return _erNameMap;
}

static BOOL isEncoreRemixTone(NSString *identifier) {
    return erNameMap()[identifier] != nil;
}

static NSArray *_eiAlertToneIds = nil;
static NSArray *eiAlertToneIdentifiers(void) {
    if (!_eiAlertToneIds) {
        _eiAlertToneIds = @[
            @"texttone:Antic", @"texttone:Cheers", @"texttone:Droplet",
            @"texttone:Handoff", @"texttone:Milestone", @"texttone:Passage",
            @"texttone:Portal", @"texttone:Rattle", @"texttone:Rebound",
            @"texttone:Slide", @"texttone:Welcome",
        ];
    }
    return _eiAlertToneIds;
}

// ============================================================
// Localized names from the EI loctable (loaded once, cached)
// ============================================================

static NSDictionary *_eiLocalizedNames = nil;

static void ensureLocalizedNamesLoaded(void) {
    if (_eiLocalizedNames) return;

    NSString *loctablePath = EI_BASE_DIR @"/TL-EncoreInfinitum.loctable";
    NSDictionary *loctable = [NSDictionary dictionaryWithContentsOfFile:loctablePath];
    if (!loctable) {
        _eiLocalizedNames = @{};
        return;
    }

    NSString *lang = [[NSLocale preferredLanguages] firstObject];
    NSDictionary *translations = loctable[lang];
    if (!translations) {
        NSString *base = [[lang componentsSeparatedByString:@"-"] firstObject];
        translations = loctable[base];
    }
    if (!translations) {
        translations = loctable[@"en"];
    }

    _eiLocalizedNames = translations ?: @{};
}

static NSString *eiLocalizedName(NSString *identifier) {
    // Check EncoreRemix names first (hardcoded English, no loctable)
    NSString *erName = erNameMap()[identifier];
    if (erName) return erName;
    ensureLocalizedNamesLoaded();
    return _eiLocalizedNames[identifier];
}

static BOOL isEncoreInfinitumTone(NSString *identifier) {
    if (isEncoreRemixTone(identifier)) return YES;
    ensureLocalizedNamesLoaded();
    return _eiLocalizedNames[identifier] != nil;
}

// ============================================================
// Track currently-playing tone for vibration resolution
// ============================================================

static NSString *_currentPlayingToneIdentifier = nil;

// ============================================================
// File path resolution helpers
// ============================================================

static NSString *eiFilePathForIdentifier(NSString *identifier) {
    if ([identifier hasPrefix:@"system:"]) {
        NSString *name = [identifier substringFromIndex:7];
        NSString *suffix = isEncoreRemixTone(identifier) ? @"EncoreRemix" : @"EncoreInfinitum";
        return [NSString stringWithFormat:@"%@/%@-%@.m4r", EI_RINGTONES_DIR, name, suffix];
    } else if ([identifier hasPrefix:@"texttone:"]) {
        NSString *name = [identifier substringFromIndex:9];
        return [NSString stringWithFormat:@"%@/%@-EncoreInfinitum.m4r", EI_ALERTTONES_DIR, name];
    }
    return nil;
}

// ============================================================
// TKTonePickerController — inject EI tones into picker data
// ============================================================

%hook TKTonePickerController

- (void)_playToneWithIdentifier:(NSString *)identifier {
    _currentPlayingToneIdentifier = [identifier copy];
    %orig;
}

- (void)stopPlayingWithFadeOut:(BOOL)fadeOut {
    _currentPlayingToneIdentifier = nil;
    %orig;
}

- (id)_loadRingtonesFromPlist {
    id result = %orig;
    if ([result isKindOfClass:[NSDictionary class]]) {
        NSMutableDictionary *dict = [result mutableCopy];
        NSMutableArray *modern = [dict[@"modern"] mutableCopy] ?: [NSMutableArray array];

        NSFileManager *fm = [NSFileManager defaultManager];
        for (NSString *toneId in eiRingtoneIdentifiers()) {
            if (![modern containsObject:toneId]) {
                NSString *path = eiFilePathForIdentifier(toneId);
                if (path && [fm fileExistsAtPath:path]) {
                    [modern addObject:toneId];
                }
            }
        }
        for (NSString *toneId in erRingtoneIdentifiers()) {
            if (![modern containsObject:toneId]) {
                NSString *path = eiFilePathForIdentifier(toneId);
                if (path && [fm fileExistsAtPath:path]) {
                    [modern addObject:toneId];
                }
            }
        }

        dict[@"modern"] = modern;
        return dict;
    }
    return result;
}

- (id)_loadAlertTonesFromPlist {
    id result = %orig;
    if ([result isKindOfClass:[NSDictionary class]]) {
        NSMutableDictionary *dict = [result mutableCopy];
        NSMutableArray *modern = [dict[@"modern"] mutableCopy] ?: [NSMutableArray array];

        NSFileManager *fm = [NSFileManager defaultManager];
        for (NSString *toneId in eiAlertToneIdentifiers()) {
            if (![modern containsObject:toneId]) {
                NSString *path = eiFilePathForIdentifier(toneId);
                if (path && [fm fileExistsAtPath:path]) {
                    [modern addObject:toneId];
                }
            }
        }

        dict[@"modern"] = modern;
        return dict;
    }
    return result;
}

%end

// ============================================================
// TLToneManager — file paths, validation, localized names
// ============================================================

%hook TLToneManager

- (NSString *)filePathForToneIdentifier:(NSString *)identifier {
    // Check EI tones FIRST — %orig returns a default fallback path (e.g. Reflection.m4r)
    // for unknown identifiers, which exists on disk and would short-circuit EI resolution.
    if (isEncoreInfinitumTone(identifier)) {
        NSString *eiPath = eiFilePathForIdentifier(identifier);
        if (eiPath && [[NSFileManager defaultManager] fileExistsAtPath:eiPath]) {
            return eiPath;
        }
    }
    return %orig;
}

- (NSString *)_filePathForToneIdentifier:(NSString *)identifier isValid:(BOOL *)valid {
    if (isEncoreInfinitumTone(identifier)) {
        NSString *eiPath = eiFilePathForIdentifier(identifier);
        if (eiPath && [[NSFileManager defaultManager] fileExistsAtPath:eiPath]) {
            if (valid) *valid = YES;
            return eiPath;
        }
    }
    return %orig;
}

- (BOOL)toneWithIdentifierIsValid:(NSString *)identifier {
    if (isEncoreInfinitumTone(identifier)) {
        NSString *path = eiFilePathForIdentifier(identifier);
        if (path && [[NSFileManager defaultManager] fileExistsAtPath:path]) {
            return YES;
        }
    }
    return %orig;
}

- (BOOL)_toneWithIdentifierIsValid:(NSString *)identifier {
    if (isEncoreInfinitumTone(identifier)) {
        NSString *path = eiFilePathForIdentifier(identifier);
        if (path && [[NSFileManager defaultManager] fileExistsAtPath:path]) {
            return YES;
        }
    }
    return %orig;
}

- (NSString *)nameForToneIdentifier:(NSString *)identifier {
    NSString *eiName = eiLocalizedName(identifier);
    if (eiName) return eiName;
    return %orig;
}

- (NSString *)_localizedNameOfToneWithIdentifier:(NSString *)identifier {
    NSString *eiName = eiLocalizedName(identifier);
    if (eiName) return eiName;
    return %orig;
}

- (NSString *)subtitleForToneIdentifier:(NSString *)identifier {
    if (isEncoreRemixTone(identifier)) {
        return @"Encore Remix";
    }
    if (isEncoreInfinitumTone(identifier)) {
        return @"Encore Infinitum";
    }
    return %orig;
}

%end

// ============================================================
// TLAlertSystemSoundController — provide audio for EI tones
// The stock _soundForAlert: uses an internal tone cache that doesn't
// know about our injected EI tones, resulting in TLSystemSound with
// nil URL. We intercept and create a proper sound with the correct URL.
// ============================================================

%hook TLAlertSystemSoundController

+ (id)_soundForAlert:(TLAlert *)alert toneIdentifierForDeemphasizingAlert:(id)deempId {
    NSString *toneId = [alert toneIdentifier];
    if (toneId && isEncoreInfinitumTone(toneId)) {
        NSString *path = eiFilePathForIdentifier(toneId);
        if (path && [[NSFileManager defaultManager] fileExistsAtPath:path]) {
            NSURL *url = [NSURL fileURLWithPath:path];
            // soundID must be -1 (0xFFFFFFFF) to tell AudioServices to allocate a new sound ID
            // Ringtones (system: prefix) need long-form playback for looping during calls
            BOOL longForm = [toneId hasPrefix:@"system:"];
            return [[%c(TLSystemSound) alloc] initWithSoundFileURL:url soundID:(unsigned int)-1 requiresLongFormPlayback:longForm];
        }
    }
    return %orig;
}

%end

// ============================================================
// TLVibrationManager — synchronized vibrations for EI tones
// ============================================================

%hook TLVibrationManager

// Ringtone vibration approach: DON'T change identifiers (returning custom IDs
// breaks the vibration player chain on iOS 15).
// Instead, transparently swap the pattern data when an EI tone is playing.
// The identifier stays "Accent" (or whatever the user chose), keeping the
// system happy, but the actual vibration pattern played is our EI one.

// Helper: load EI vibration pattern for the currently-playing tone
static NSDictionary *eiVibrationPatternForCurrentTone(void) {
    NSString *toneId = _currentPlayingToneIdentifier;
    if (!toneId) return nil;

    NSString *name = nil;
    if ([toneId hasPrefix:@"system:"]) {
        name = [toneId substringFromIndex:7];
    } else if ([toneId hasPrefix:@"texttone:"]) {
        name = [toneId substringFromIndex:9];
    }
    if (!name) return nil;

    NSString *vibName = [name stringByReplacingOccurrencesOfString:@" " withString:@"_"];
    NSString *path = [NSString stringWithFormat:@"%@/%@-EncoreInfinitum.plist", EI_VIBRATIONS_DIR, vibName];
    return [NSDictionary dictionaryWithContentsOfFile:path];
}

// Map tone identifiers to EI synchronized vibration identifiers (for alert tones)
- (NSString *)_synchronizedVibrationIdentifierForToneIdentifier:(NSString *)identifier {
    NSString *name = nil;
    if ([identifier hasPrefix:@"system:"]) {
        name = [identifier substringFromIndex:7];
    } else if ([identifier hasPrefix:@"texttone:"]) {
        name = [identifier substringFromIndex:9];
    }

    if (name) {
        NSString *vibName = [name stringByReplacingOccurrencesOfString:@" " withString:@"_"];
        NSString *eiVibPath = [NSString stringWithFormat:
            @"%@/%@-EncoreInfinitum.plist", EI_VIBRATIONS_DIR, vibName];
        if ([[NSFileManager defaultManager] fileExistsAtPath:eiVibPath]) {
            return [NSString stringWithFormat:@"synchronizedvibration:%@-EncoreInfinitum", vibName];
        }
    }

    return %orig;
}

- (BOOL)vibrationWithIdentifierIsValid:(NSString *)identifier {
    if ([identifier hasPrefix:@"synchronizedvibration:"] && [identifier hasSuffix:@"-EncoreInfinitum"]) {
        NSString *name = [identifier substringFromIndex:[@"synchronizedvibration:" length]];
        NSString *path = [NSString stringWithFormat:
            @"%@/%@.plist", EI_VIBRATIONS_DIR, name];
        if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
            return YES;
        }
    }
    return %orig;
}

// This is the method that loads vibration data for the Taptic Engine.
// Two strategies:
// 1. For ringtones: when an EI tone is playing, swap the pattern data
//    regardless of the identifier (Accent, etc.) — keeps system chain intact.
// 2. For alert tones: load EI vibration plists for synchronizedvibration: IDs.
- (id)_patternForSystemVibrationWithIdentifier:(NSString *)identifier shouldLogAssetPath:(BOOL)log {
    // Strategy 1: Ringtone pattern swap when EI tone is actively playing
    if (_currentPlayingToneIdentifier && isEncoreInfinitumTone(_currentPlayingToneIdentifier)) {
        NSDictionary *eiPattern = eiVibrationPatternForCurrentTone();
        if (eiPattern) return eiPattern;
    }
    // Strategy 2: Alert tone synchronized vibration plists
    if ([identifier hasPrefix:@"synchronizedvibration:"] && [identifier hasSuffix:@"-EncoreInfinitum"]) {
        NSString *name = [identifier substringFromIndex:[@"synchronizedvibration:" length]];
        NSString *path = [NSString stringWithFormat:@"%@/%@.plist", EI_VIBRATIONS_DIR, name];
        NSDictionary *pattern = [NSDictionary dictionaryWithContentsOfFile:path];
        if (pattern) {
            return pattern;
        }
    }
    return %orig;
}

%end

// ============================================================
// TLCapabilitiesManager — only enable modern ringtone picker
// ============================================================

%hook TLCapabilitiesManager

- (BOOL)wantsModernDefaultRingtone {
    return YES;
}

// Do NOT override hasSynchronizedVibrationsCapability or
// hasSynchronizedEmbeddedVibrationsCapability on devices without
// Taptic Engine — causes crashes in vibration playback path.

%end
