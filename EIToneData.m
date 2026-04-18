#import "EIToneData.h"

// ============================================================
// Shared globals
// ============================================================

NSString *EICurrentPlayingToneIdentifier = nil;
NSInteger EIInjectedRemixCount = 0;

// ============================================================
// Tone identifier lists
// ============================================================

static NSArray *_eiRingtoneIds = nil;
NSArray *EIRingtoneIdentifiers(void) {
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

static NSArray *_erRingtoneIds = nil;
NSArray *ERRingtoneIdentifiers(void) {
    if (!_erRingtoneIds) {
        _erRingtoneIds = @[
            @"system:Buoyant", @"system:Dreamer", @"system:Little Bird",
            @"system:Pond", @"system:Pop", @"system:Reflected",
            @"system:Surge",
        ];
    }
    return _erRingtoneIds;
}

static NSArray *_eiAlertToneIds = nil;
NSArray *EIAlertToneIdentifiers(void) {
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
// Tone classification
// ============================================================

BOOL EIIsEncoreRemixTone(NSString *identifier) {
    if (!identifier) return NO;
    // Linear scan to avoid arm64e PAC issues with NSDictionary/NSSet literals.
    for (NSString *ident in ERRingtoneIdentifiers()) {
        if ([identifier isEqualToString:ident]) return YES;
    }
    return NO;
}

// ============================================================
// Localized names (loaded once from loctable, cached)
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

NSString *EILocalizedName(NSString *identifier) {
    if (EIIsEncoreRemixTone(identifier)) {
        return [identifier substringFromIndex:7];  // strip "system:" prefix
    }
    ensureLocalizedNamesLoaded();
    return _eiLocalizedNames[identifier];
}

BOOL EIIsEncoreInfinitumTone(NSString *identifier) {
    if (!identifier) return NO;
    if (EIIsEncoreRemixTone(identifier)) return YES;
    ensureLocalizedNamesLoaded();
    return _eiLocalizedNames[identifier] != nil;
}

// ============================================================
// File path resolution
// ============================================================

NSString *EIFilePathForIdentifier(NSString *identifier) {
    if ([identifier hasPrefix:@"system:"]) {
        NSString *name = [identifier substringFromIndex:7];
        NSString *suffix = EIIsEncoreRemixTone(identifier) ? @"EncoreRemix" : @"EncoreInfinitum";
        return [NSString stringWithFormat:@"%@/%@-%@.m4r", EI_RINGTONES_DIR, name, suffix];
    } else if ([identifier hasPrefix:@"texttone:"]) {
        NSString *name = [identifier substringFromIndex:9];
        return [NSString stringWithFormat:@"%@/%@-EncoreInfinitum.m4r", EI_ALERTTONES_DIR, name];
    }
    return nil;
}
