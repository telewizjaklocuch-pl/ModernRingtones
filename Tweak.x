#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

// ============================================================
// Interface declarations
// ============================================================

@interface TKTonePickerController : NSObject
- (id)_loadRingtonesFromPlist;
- (id)_loadAlertTonesFromPlist;
- (void)_playToneWithIdentifier:(NSString *)identifier;
- (void)stopPlayingWithFadeOut:(BOOL)fadeOut;
- (BOOL)_behavesAsRingtonePicker;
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

@interface TKTonePickerViewController : UIViewController
- (long long)alertType;
@end

@interface TKToneClassicsTableViewController : UIViewController
- (id)tonePickerTableViewControllerHelper;
@end

@interface TKToneClassicsPickerItem : NSObject
- (NSString *)name;
- (void)setName:(NSString *)name;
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

static BOOL isEncoreRemixTone(NSString *identifier) {
    // Avoid ObjC dictionary/set literals — on arm64e (roothide) the static
    // __NSConstantString keys have improperly PAC-signed isa pointers, causing
    // a SIGSEGV inside NSDictionary creation (which calls -copy/-hash on keys).
    // Linear scan of 7 elements is fine and sends messages only to `identifier`
    // (a system-provided string with a valid isa), not to our embedded constants.
    for (NSString *ident in erRingtoneIdentifiers()) {
        if ([identifier isEqualToString:ident]) return YES;
    }
    return NO;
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
    // EncoreRemix names = identifier minus "system:" prefix (no loctable needed)
    if (isEncoreRemixTone(identifier)) {
        return [identifier substringFromIndex:7];
    }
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

// Determine if a ClassicsVC instance is for ringtones (which includes ER tones)
// by checking the picker helper's alertType. alertType == 1 = ringtone picker.
static BOOL isClassicsForRingtones(id classicsVC) {
    id helper = [classicsVC tonePickerTableViewControllerHelper];
    return helper && [helper alertType] == 1;
}

// Per-instance flag: section split only activates after viewDidAppear to avoid
// crashing the original viewWillAppear:, which calls scrollToRowAtIndexPath:
// with a flat (section 0) index path.
static char kEISplitReady;

static BOOL isSplitActive(id vc) {
    return isClassicsForRingtones(vc) &&
           [objc_getAssociatedObject(vc, &kEISplitReady) boolValue];
}

%hook TKTonePickerController

- (void)_playToneWithIdentifier:(NSString *)identifier {
    _currentPlayingToneIdentifier = [identifier copy];
    %orig;
}

- (void)stopPlayingWithFadeOut:(BOOL)fadeOut {
    _currentPlayingToneIdentifier = nil;
    %orig;
}

// Rename the "Classic" disclosure cell to "Classic & Remixes"
- (id)_toneClassicsPickerItemAtIndex:(NSUInteger)index withToneIdentifier:(NSString *)identifier belowTonePickerItem:(id)item {
    id result = %orig;
    if (result && [result respondsToSelector:@selector(setName:)]) {
        [result setName:@"Classic & Remixes"];
    }
    return result;
}

- (id)_loadRingtonesFromPlist {
    id result = %orig;
    if ([result isKindOfClass:[NSDictionary class]]) {
        NSMutableDictionary *dict = [result mutableCopy];
        NSMutableArray *modern = [dict[@"modern"] mutableCopy] ?: [NSMutableArray array];
        NSMutableArray *classic = [dict[@"classic"] mutableCopy] ?: [NSMutableArray array];

        NSFileManager *fm = [NSFileManager defaultManager];
        TLToneManager *tm = [%c(TLToneManager) sharedToneManager];

        // EI ringtones in the main (modern) list
        for (NSString *toneId in eiRingtoneIdentifiers()) {
            if (![modern containsObject:toneId]) {
                NSString *path = eiFilePathForIdentifier(toneId);
                if (path && [fm fileExistsAtPath:path]) {
                    [modern addObject:toneId];
                }
            }
        }

        // Sort modern alphabetically (keep <default> first)
        BOOL hasDefault = [modern containsObject:@"<default>"];
        if (hasDefault) [modern removeObject:@"<default>"];
        [modern sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
            NSString *nameA = [tm nameForToneIdentifier:a] ?: a;
            NSString *nameB = [tm nameForToneIdentifier:b] ?: b;
            return [nameA localizedCaseInsensitiveCompare:nameB];
        }];
        if (hasDefault) [modern insertObject:@"<default>" atIndex:0];

        // Build classic array: ER tones first (sorted), then original classics (sorted).
        // This ordering lets ClassicsVC show 2 sections by index split.
        NSMutableArray *erTones = [NSMutableArray array];
        for (NSString *toneId in erRingtoneIdentifiers()) {
            if (![classic containsObject:toneId]) {
                NSString *path = eiFilePathForIdentifier(toneId);
                if (path && [fm fileExistsAtPath:path]) {
                    [erTones addObject:toneId];
                }
            }
        }
        [erTones sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
            NSString *nameA = [tm nameForToneIdentifier:a] ?: a;
            NSString *nameB = [tm nameForToneIdentifier:b] ?: b;
            return [nameA localizedCaseInsensitiveCompare:nameB];
        }];
        // Sort original classics
        [classic sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
            NSString *nameA = [tm nameForToneIdentifier:a] ?: a;
            NSString *nameB = [tm nameForToneIdentifier:b] ?: b;
            return [nameA localizedCaseInsensitiveCompare:nameB];
        }];
        // Combine: [ER..., Classic...]
        NSMutableArray *combined = [NSMutableArray arrayWithArray:erTones];
        [combined addObjectsFromArray:classic];

        dict[@"modern"] = modern;
        dict[@"classic"] = combined;
        dict[@"sort"] = @NO; // We sorted ourselves; prevent picker from re-sorting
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
// TKToneClassicsTableViewController — split into Remixes + Classic
// ============================================================

// The classic identifiers array is ordered: [ER tones..., Classic tones...]
// We split into 2 sections:
//   Section 0: "Remixes" — first erCount items in the flat array
//   Section 1: "Classic" — remaining items

%hook TKToneClassicsTableViewController

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    if (isSplitActive(self)) {
        NSInteger erCount = (NSInteger)[erRingtoneIdentifiers() count];
        if (erCount > 0) return 2;
    }
    return %orig;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSInteger total = %orig(tableView, 0);  // original flat count
    NSInteger erCount = (NSInteger)[erRingtoneIdentifiers() count];

    if (!isSplitActive(self) || erCount <= 0 || total <= erCount) return %orig;

    if (section == 0) {
        return erCount;  // Remixes
    } else {
        return total - erCount;  // Classic originals
    }
}

%new
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (!isSplitActive(self)) return nil;
    if (section == 0) return @"Remixes";
    return @"Classic";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!isSplitActive(self)) return %orig;
    NSInteger erCount = (NSInteger)[erRingtoneIdentifiers() count];
    NSInteger flatRow;
    if (indexPath.section == 0) {
        flatRow = indexPath.row;
    } else {
        flatRow = erCount + indexPath.row;
    }
    NSIndexPath *mapped = [NSIndexPath indexPathForRow:flatRow inSection:0];
    return %orig(tableView, mapped);
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!isSplitActive(self)) { %orig; return; }
    NSInteger erCount = (NSInteger)[erRingtoneIdentifiers() count];
    NSInteger flatRow = (indexPath.section == 0) ? indexPath.row : erCount + indexPath.row;
    NSIndexPath *mapped = [NSIndexPath indexPathForRow:flatRow inSection:0];
    %orig(tableView, mapped);
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!isSplitActive(self)) { %orig; return; }
    NSInteger erCount = (NSInteger)[erRingtoneIdentifiers() count];
    NSInteger flatRow = (indexPath.section == 0) ? indexPath.row : erCount + indexPath.row;
    NSIndexPath *mapped = [NSIndexPath indexPathForRow:flatRow inSection:0];
    %orig(tableView, cell, mapped);
}

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (isClassicsForRingtones(self) && !isSplitActive(self)) {
        objc_setAssociatedObject(self, &kEISplitReady, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        self.title = @"Classic & Remixes";
        UITableView *tv = [self.view isKindOfClass:[UITableView class]] ? (UITableView *)self.view : nil;
        if (tv) [tv reloadData];
    }
}

%end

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
