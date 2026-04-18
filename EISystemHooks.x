#import "EIToneData.h"

// ============================================================
// TLToneManager — resolve EI tone identifiers to files and names
// ============================================================

%hook TLToneManager

- (NSString *)filePathForToneIdentifier:(NSString *)identifier {
    if (EIIsEncoreInfinitumTone(identifier)) {
        NSString *eiPath = EIFilePathForIdentifier(identifier);
        if (eiPath && [[NSFileManager defaultManager] fileExistsAtPath:eiPath]) {
            return eiPath;
        }
    }
    return %orig;
}

- (NSString *)_filePathForToneIdentifier:(NSString *)identifier isValid:(BOOL *)valid {
    if (EIIsEncoreInfinitumTone(identifier)) {
        NSString *eiPath = EIFilePathForIdentifier(identifier);
        if (eiPath && [[NSFileManager defaultManager] fileExistsAtPath:eiPath]) {
            if (valid) *valid = YES;
            return eiPath;
        }
    }
    return %orig;
}

- (BOOL)toneWithIdentifierIsValid:(NSString *)identifier {
    if (EIIsEncoreInfinitumTone(identifier)) {
        NSString *path = EIFilePathForIdentifier(identifier);
        if (path && [[NSFileManager defaultManager] fileExistsAtPath:path]) {
            return YES;
        }
    }
    return %orig;
}

- (BOOL)_toneWithIdentifierIsValid:(NSString *)identifier {
    if (EIIsEncoreInfinitumTone(identifier)) {
        NSString *path = EIFilePathForIdentifier(identifier);
        if (path && [[NSFileManager defaultManager] fileExistsAtPath:path]) {
            return YES;
        }
    }
    return %orig;
}

- (NSString *)nameForToneIdentifier:(NSString *)identifier {
    NSString *eiName = EILocalizedName(identifier);
    if (eiName) return eiName;
    return %orig;
}

- (NSString *)_localizedNameOfToneWithIdentifier:(NSString *)identifier {
    NSString *eiName = EILocalizedName(identifier);
    if (eiName) return eiName;
    return %orig;
}

- (NSString *)subtitleForToneIdentifier:(NSString *)identifier {
    if (EIIsEncoreRemixTone(identifier)) return @"Encore Remix";
    if (EIIsEncoreInfinitumTone(identifier)) return @"Encore Infinitum";
    return %orig;
}

%end

// ============================================================
// TLAlertSystemSoundController — provide audio for EI tones
// ============================================================

%hook TLAlertSystemSoundController

+ (id)_soundForAlert:(TLAlert *)alert toneIdentifierForDeemphasizingAlert:(id)deempId {
    NSString *toneId = [alert toneIdentifier];
    if (toneId && EIIsEncoreInfinitumTone(toneId)) {
        NSString *path = EIFilePathForIdentifier(toneId);
        if (path && [[NSFileManager defaultManager] fileExistsAtPath:path]) {
            NSURL *url = [NSURL fileURLWithPath:path];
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

static NSDictionary *eiVibrationPatternForCurrentTone(void) {
    NSString *toneId = EICurrentPlayingToneIdentifier;
    if (!toneId) return nil;

    NSString *name = nil;
    if ([toneId hasPrefix:@"system:"])        name = [toneId substringFromIndex:7];
    else if ([toneId hasPrefix:@"texttone:"]) name = [toneId substringFromIndex:9];
    if (!name) return nil;

    NSString *vibName = [name stringByReplacingOccurrencesOfString:@" " withString:@"_"];
    NSString *path = [NSString stringWithFormat:@"%@/%@-EncoreInfinitum.plist", EI_VIBRATIONS_DIR, vibName];
    return [NSDictionary dictionaryWithContentsOfFile:path];
}

- (NSString *)_synchronizedVibrationIdentifierForToneIdentifier:(NSString *)identifier {
    NSString *name = nil;
    if ([identifier hasPrefix:@"system:"])        name = [identifier substringFromIndex:7];
    else if ([identifier hasPrefix:@"texttone:"]) name = [identifier substringFromIndex:9];

    if (name) {
        NSString *vibName = [name stringByReplacingOccurrencesOfString:@" " withString:@"_"];
        NSString *eiVibPath = [NSString stringWithFormat:@"%@/%@-EncoreInfinitum.plist", EI_VIBRATIONS_DIR, vibName];
        if ([[NSFileManager defaultManager] fileExistsAtPath:eiVibPath]) {
            return [NSString stringWithFormat:@"synchronizedvibration:%@-EncoreInfinitum", vibName];
        }
    }
    return %orig;
}

- (BOOL)vibrationWithIdentifierIsValid:(NSString *)identifier {
    if ([identifier hasPrefix:@"synchronizedvibration:"] && [identifier hasSuffix:@"-EncoreInfinitum"]) {
        NSString *name = [identifier substringFromIndex:[@"synchronizedvibration:" length]];
        NSString *path = [NSString stringWithFormat:@"%@/%@.plist", EI_VIBRATIONS_DIR, name];
        if ([[NSFileManager defaultManager] fileExistsAtPath:path]) return YES;
    }
    return %orig;
}

- (id)_patternForSystemVibrationWithIdentifier:(NSString *)identifier shouldLogAssetPath:(BOOL)log {
    // Ringtone: swap pattern when an EI tone is actively playing
    if (EICurrentPlayingToneIdentifier && EIIsEncoreInfinitumTone(EICurrentPlayingToneIdentifier)) {
        NSDictionary *eiPattern = eiVibrationPatternForCurrentTone();
        if (eiPattern) return eiPattern;
    }
    // Alert tone: load EI vibration plists for synchronizedvibration: identifiers
    if ([identifier hasPrefix:@"synchronizedvibration:"] && [identifier hasSuffix:@"-EncoreInfinitum"]) {
        NSString *name = [identifier substringFromIndex:[@"synchronizedvibration:" length]];
        NSString *path = [NSString stringWithFormat:@"%@/%@.plist", EI_VIBRATIONS_DIR, name];
        NSDictionary *pattern = [NSDictionary dictionaryWithContentsOfFile:path];
        if (pattern) return pattern;
    }
    return %orig;
}

%end

// ============================================================
// TLCapabilitiesManager — enable modern ringtone picker
// ============================================================

%hook TLCapabilitiesManager

- (BOOL)wantsModernDefaultRingtone {
    return YES;
}

%end
