#import "EIToneData.h"

// ============================================================
// Per-instance flag for section split.
// The split only activates after viewDidAppear to avoid crashing
// the original viewWillAppear:, which calls scrollToRowAtIndexPath:
// with a flat (section 0) index path.
// ============================================================

static char kEISplitReady;

static BOOL isClassicsForRingtones(id classicsVC) {
    id helper = [classicsVC tonePickerTableViewControllerHelper];
    return helper && [helper alertType] == 1;
}

static BOOL isSplitActive(id vc) {
    if (EIInjectedRemixCount <= 0) return NO;
    return isClassicsForRingtones(vc) &&
           [objc_getAssociatedObject(vc, &kEISplitReady) boolValue];
}

// ============================================================
// TKTonePickerController — inject EI/ER tones into picker data
// ============================================================

%hook TKTonePickerController

- (void)_playToneWithIdentifier:(NSString *)identifier {
    EICurrentPlayingToneIdentifier = [identifier copy];
    %orig;
}

- (void)stopPlayingWithFadeOut:(BOOL)fadeOut {
    EICurrentPlayingToneIdentifier = nil;
    %orig;
}

// Rename the "Klassisch"/"Classic" parent cell when ER remix tones exist.
// The `belowTonePickerItem:` parameter is a TKTonePickerItem (subclass of
// TKPickerSelectableItem) whose `text` property controls the disclosure cell
// label in the main ringtone list (e.g., "Klassisch >").
- (id)_toneClassicsPickerItemAtIndex:(NSUInteger)index withToneIdentifier:(NSString *)identifier belowTonePickerItem:(id)item {
    id result = %orig;
    if (EIInjectedRemixCount > 0 && [self _behavesAsRingtonePicker] && item &&
        [item respondsToSelector:@selector(text)] &&
        [item respondsToSelector:@selector(_setText:)]) {
        NSString *origText = [item text];
        if (origText && ![origText containsString:@"Remixes"]) {
            [item _setText:[NSString stringWithFormat:@"%@ & Remixes", origText]];
        }
    }
    return result;
}

- (id)_loadRingtonesFromPlist {
    id result = %orig;
    if (![result isKindOfClass:[NSDictionary class]]) return result;

    NSMutableDictionary *dict = [result mutableCopy];
    NSMutableArray *modern = [dict[@"modern"] mutableCopy] ?: [NSMutableArray array];
    NSMutableArray *classic = [dict[@"classic"] mutableCopy] ?: [NSMutableArray array];
    NSFileManager *fm = [NSFileManager defaultManager];
    TLToneManager *tm = [%c(TLToneManager) sharedToneManager];

    // Inject EI ringtones into the modern (main) list
    for (NSString *toneId in EIRingtoneIdentifiers()) {
        if (![modern containsObject:toneId]) {
            NSString *path = EIFilePathForIdentifier(toneId);
            if (path && [fm fileExistsAtPath:path]) {
                [modern addObject:toneId];
            }
        }
    }

    // Sort modern alphabetically, keeping <default> first
    BOOL hasDefault = [modern containsObject:@"<default>"];
    if (hasDefault) [modern removeObject:@"<default>"];
    [modern sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        NSString *nameA = [tm nameForToneIdentifier:a] ?: a;
        NSString *nameB = [tm nameForToneIdentifier:b] ?: b;
        return [nameA localizedCaseInsensitiveCompare:nameB];
    }];
    if (hasDefault) [modern insertObject:@"<default>" atIndex:0];

    // Inject ER remix tones into the classic list (prepended before originals).
    // This ordering enables the ClassicsVC section split by index.
    NSMutableArray *erTones = [NSMutableArray array];
    for (NSString *toneId in ERRingtoneIdentifiers()) {
        if (![classic containsObject:toneId]) {
            NSString *path = EIFilePathForIdentifier(toneId);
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
    [classic sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        NSString *nameA = [tm nameForToneIdentifier:a] ?: a;
        NSString *nameB = [tm nameForToneIdentifier:b] ?: b;
        return [nameA localizedCaseInsensitiveCompare:nameB];
    }];

    // Record how many ER tones were actually injected
    EIInjectedRemixCount = (NSInteger)[erTones count];

    // Combine: [ER tones..., Classic tones...]
    NSMutableArray *combined = [NSMutableArray arrayWithArray:erTones];
    [combined addObjectsFromArray:classic];

    dict[@"modern"] = modern;
    dict[@"classic"] = combined;
    dict[@"sort"] = @NO;  // We sorted ourselves; prevent picker from re-sorting
    return dict;
}

- (id)_loadAlertTonesFromPlist {
    id result = %orig;
    if (![result isKindOfClass:[NSDictionary class]]) return result;

    NSMutableDictionary *dict = [result mutableCopy];
    NSMutableArray *modern = [dict[@"modern"] mutableCopy] ?: [NSMutableArray array];
    NSFileManager *fm = [NSFileManager defaultManager];

    for (NSString *toneId in EIAlertToneIdentifiers()) {
        if (![modern containsObject:toneId]) {
            NSString *path = EIFilePathForIdentifier(toneId);
            if (path && [fm fileExistsAtPath:path]) {
                [modern addObject:toneId];
            }
        }
    }

    dict[@"modern"] = modern;
    return dict;
}

%end

// ============================================================
// TKToneClassicsTableViewController — split into Remixes + Classic
// ============================================================

%hook TKToneClassicsTableViewController

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    if (isSplitActive(self) && EIInjectedRemixCount > 0) return 2;
    return %orig;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSInteger total = %orig(tableView, 0);  // original flat count
    NSInteger erCount = EIInjectedRemixCount;

    if (!isSplitActive(self) || erCount <= 0 || total <= erCount) return %orig;

    return (section == 0) ? erCount : total - erCount;
}

%new
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (!isSplitActive(self)) return nil;
    return (section == 0) ? @"Remixes" : @"Classic";
}

// Map 2-section index paths back to the flat (section 0) layout that the
// original implementation expects.
static NSIndexPath *flatIndexPath(NSIndexPath *indexPath) {
    if (indexPath.section == 0) return [NSIndexPath indexPathForRow:indexPath.row inSection:0];
    return [NSIndexPath indexPathForRow:EIInjectedRemixCount + indexPath.row inSection:0];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!isSplitActive(self)) return %orig;
    return %orig(tableView, flatIndexPath(indexPath));
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!isSplitActive(self)) { %orig; return; }
    %orig(tableView, flatIndexPath(indexPath));
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!isSplitActive(self)) { %orig; return; }
    %orig(tableView, cell, flatIndexPath(indexPath));
}

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (EIInjectedRemixCount > 0 && isClassicsForRingtones(self) && !isSplitActive(self)) {
        objc_setAssociatedObject(self, &kEISplitReady, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        // Append "& Remixes" to the localized title if not already present
        NSString *currentTitle = self.title;
        if (currentTitle && ![currentTitle containsString:@"Remixes"]) {
            self.title = [NSString stringWithFormat:@"%@ & Remixes", currentTitle];
        }

        UITableView *tv = [self.view isKindOfClass:[UITableView class]] ? (UITableView *)self.view : nil;
        if (tv) [tv reloadData];
    }
}

%end
