//
//  ViewController.m
//  Extractor
//
//  Created by Tom Kidd on 1/21/22.
//

#import "ViewController.h"
#include "cli/extract.hpp"
#include "util/log.hpp"

// innoextract's error/warning counters are static and never reset, since the real
// CLI only runs once per process. Reset them so "Done with N errors" is per-run.
static void resetLogCounts() {
    logger::total_errors = 0;
    logger::total_warnings = 0;
}

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [_textOutput setFont:[NSFont fontWithName:@"Courier New" size:10]];
    
    NSClickGestureRecognizer *click = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(myTextFieldClicked:)];
    [self.textLink addGestureRecognizer:click];
    
    NSMutableAttributedString *str = [[self.textLink attributedStringValue] mutableCopy];

    [str addAttribute:NSUnderlineStyleAttributeName value:[NSNumber numberWithInt:NSUnderlineStyleSingle] range:NSMakeRange(0, str.length)];

    [self.textLink setAttributedStringValue:str];
    
    // Show the pointing hand cursor while hovering over the link, like a web page.
    // NSTrackingInVisibleRect keeps the tracked area in sync with the label's bounds.
    NSTrackingArea *linkTracking = [[NSTrackingArea alloc] initWithRect:NSZeroRect
                                                                options:NSTrackingMouseEnteredAndExited | NSTrackingActiveInActiveApp | NSTrackingInVisibleRect
                                                                  owner:self
                                                               userInfo:nil];
    [self.textLink addTrackingArea:linkTracking];
}

- (void)mouseEntered:(NSEvent *)event {
    [[NSCursor pointingHandCursor] set];
}

- (void)mouseExited:(NSEvent *)event {
    [[NSCursor arrowCursor] set];
}

- (void)myTextFieldClicked:(id)sender {
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"https://www.macsourceports.com"]];
}

- (void)viewDidAppear {
    [super viewDidAppear];
    self.view.window.styleMask &= ~NSWindowStyleMaskResizable;
}


- (void)setRepresentedObject:(id)representedObject {
    [super setRepresentedObject:representedObject];

    // Update the view, if already loaded.
}

- (IBAction)listFiles:(NSButton *)sender {

    if ([[_textInputFile stringValue] length] == 0) {
        NSAlert *alert = [NSAlert new];
        [alert setMessageText:@"You must select an input file"];
        [alert addButtonWithTitle:@"OK"];
        [alert runModal];
        return;
    }
    
    NSMutableArray *array = [NSMutableArray arrayWithObjects: @"innoextract", @"-l", nil];
    [self addLanguageArgumentsTo:array];
    [array addObject:[_textInputFile stringValue]];
    
    std::ostringstream local;
    
    auto cout_buff = std::cout.rdbuf(); // save pointer to std::cout buffer
    auto cerr_buff = std::cerr.rdbuf(); // and std::cerr, where errors/warnings go
     
    std::cout.rdbuf(local.rdbuf()); // substitute internal std::cout buffer with
                                    // buffer of 'local' object
    std::cerr.rdbuf(local.rdbuf());

    // now std::cout work with 'local' buffer
    resetLogCounts();
    cli_main((int)array.count, cArrayFromNSArray(array));

    // go back to old buffer
    std::cout.rdbuf(cout_buff);
    std::cerr.rdbuf(cerr_buff);
    
    [_textOutput setString:[NSString stringWithCString:local.str().c_str() encoding:NSUTF8StringEncoding]];
    [_textOutput scrollToEndOfDocument:self];
}

- (IBAction)extractFiles:(NSButton *)sender {
    
    if ([[_textInputFile stringValue] length] == 0) {
        NSAlert *alert = [NSAlert new];
        [alert setMessageText:@"You must select an input file"];
        [alert addButtonWithTitle:@"OK"];
        [alert runModal];
        return;
    }
    
    if ([[_textOutputDirectory stringValue] length] == 0) {
        NSAlert *alert = [NSAlert new];
        [alert setMessageText:@"You must select an output directory"];
        [alert addButtonWithTitle:@"OK"];
        [alert runModal];
        return;
    }
    
    NSFileManager *fileManager = [NSFileManager new];
    BOOL isDir;
    BOOL exists = [fileManager fileExistsAtPath:[_textOutputDirectory stringValue] isDirectory:&isDir];
    
    if (!exists) {
        NSAlert *alert = [NSAlert new];
        [alert setMessageText:@"Output path does not exist"];
        [alert addButtonWithTitle:@"OK"];
        [alert runModal];
        return;
    }
    
    if (!isDir) {
        NSAlert *alert = [NSAlert new];
        [alert setMessageText:@"Output path is not a directory"];
        [alert addButtonWithTitle:@"OK"];
        [alert runModal];
        return;
    }
    

    NSMutableArray *array = [NSMutableArray arrayWithObjects: @"innoextract", nil];
    [self addLanguageArgumentsTo:array];
    [array addObjectsFromArray:@[@"-d", [_textOutputDirectory stringValue], [_textInputFile stringValue]]];
    
    std::ostringstream local;
    
    auto cout_buff = std::cout.rdbuf(); // save pointer to std::cout buffer
    auto cerr_buff = std::cerr.rdbuf(); // and std::cerr, where errors/warnings go
     
    std::cout.rdbuf(local.rdbuf()); // substitute internal std::cout buffer with
                                    // buffer of 'local' object
    std::cerr.rdbuf(local.rdbuf());

    // now std::cout work with 'local' buffer
    resetLogCounts();
    cli_main((int)array.count, cArrayFromNSArray(array));

    // go back to old buffer
    std::cout.rdbuf(cout_buff);
    std::cerr.rdbuf(cerr_buff);
    
    [_textOutput setString:[NSString stringWithCString:local.str().c_str() encoding:NSUTF8StringEncoding]];
    [_textOutput scrollToEndOfDocument:self];
}

- (IBAction)chooseInputFile:(NSButton *)sender {
    NSOpenPanel* openDlg = [NSOpenPanel openPanel];
    NSArray* fileTypes = [NSArray arrayWithObjects:@"exe", @"EXE", nil];
    [openDlg setCanChooseFiles:YES];
    [openDlg setAllowsMultipleSelection:NO];
    [openDlg setCanChooseDirectories:NO];
    [openDlg setAllowedFileTypes:fileTypes];
    if ( [openDlg runModal] == NSModalResponseOK )
    {
        NSArray* urls = [openDlg URLs];
        for(int i = 0; i < [urls count]; i++ )
        {
            NSString* url = [[urls objectAtIndex:i] path];
            [_textInputFile setStringValue:url];
        }
        [self loadLanguages];
    }
}

// Called when the user types or pastes a path into the input file field
- (IBAction)inputFileChanged:(NSTextField *)sender {
    [self loadLanguages];
}

// "Runs" innoextract --list-languages on the input file and populates the
// language dropdown. The dropdown is only shown if there is more than one language.
- (void)loadLanguages {
    [_popupLanguage removeAllItems];
    [_popupLanguage setHidden:YES];
    [_labelLanguage setHidden:YES];
    
    NSString *inputFile = [_textInputFile stringValue];
    if ([inputFile length] == 0 || ![[NSFileManager defaultManager] fileExistsAtPath:inputFile]) {
        return;
    }
    
    // --silent makes innoextract print one "<name> <language name>" line per language
    NSArray *array = [NSArray arrayWithObjects: @"innoextract", @"--list-languages", @"--silent", inputFile, nil];
    
    std::ostringstream local;
    auto cout_buff = std::cout.rdbuf();
    std::cout.rdbuf(local.rdbuf());
    resetLogCounts();
    cli_main((int)array.count, cArrayFromNSArray(array));
    std::cout.rdbuf(cout_buff);
    
    NSMutableArray<NSString *> *codes = [NSMutableArray array];
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    
    NSString *output = [NSString stringWithCString:local.str().c_str() encoding:NSUTF8StringEncoding];
    for (NSString *line in [output componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if ([trimmed length] == 0) {
            continue;
        }
        
        NSString *code = trimmed;
        NSString *name = @"";
        NSString *title = trimmed;
        NSRange space = [trimmed rangeOfString:@" "];
        if (space.location != NSNotFound) {
            code = [trimmed substringToIndex:space.location];
            name = [[trimmed substringFromIndex:space.location + 1] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            title = [NSString stringWithFormat:@"%@ (%@)", name, code];
        }
        
        [_popupLanguage addItemWithTitle:title];
        [[_popupLanguage lastItem] setRepresentedObject:code];
        [codes addObject:code];
        [names addObject:name];
    }
    
    if ([_popupLanguage numberOfItems] > 1) {
        NSInteger preferred = [self indexOfPreferredLanguageInCodes:codes names:names];
        [_popupLanguage selectItemAtIndex:(preferred != NSNotFound ? preferred : 0)];
        [_popupLanguage setHidden:NO];
        [_labelLanguage setHidden:NO];
    }
}

// Finds the installer language that best matches the user's preferred macOS languages.
// Installers aren't consistent: GOG Galaxy ones use codes like "en-US", classic Inno Setup
// ones use names like "english" or "german". So for each preferred language (in order),
// try an exact code match, then a base language match ("en" vs "en-GB"), then a name match.
- (NSInteger)indexOfPreferredLanguageInCodes:(NSArray<NSString *> *)codes names:(NSArray<NSString *> *)names {
    NSStringCompareOptions options = NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch;
    NSCharacterSet *separators = [NSCharacterSet characterSetWithCharactersInString:@"-_"];
    NSLocale *english = [NSLocale localeWithLocaleIdentifier:@"en"];
    
    for (NSString *preferred in [NSLocale preferredLanguages]) {
        NSString *preferredCode = [preferred stringByReplacingOccurrencesOfString:@"_" withString:@"-"];
        NSString *baseCode = [[preferredCode componentsSeparatedByCharactersInSet:separators] firstObject];
        NSString *englishName = [english localizedStringForLanguageCode:baseCode];
        NSString *nativeName = [[NSLocale localeWithLocaleIdentifier:baseCode] localizedStringForLanguageCode:baseCode];
        
        // Exact code match, e.g. "en-US" == "en-US"
        for (NSUInteger i = 0; i < codes.count; i++) {
            NSString *code = [codes[i] stringByReplacingOccurrencesOfString:@"_" withString:@"-"];
            if ([code compare:preferredCode options:options] == NSOrderedSame) {
                return i;
            }
        }
        
        // Base language match, e.g. "en" or "en-GB" for "en-US"
        for (NSUInteger i = 0; i < codes.count; i++) {
            NSString *codeBase = [[codes[i] componentsSeparatedByCharactersInSet:separators] firstObject];
            if ([codeBase compare:baseCode options:options] == NSOrderedSame) {
                return i;
            }
        }
        
        // Name match, e.g. "english" / "English" / "Deutsch"
        for (NSUInteger i = 0; i < codes.count; i++) {
            for (NSString *candidate in @[codes[i], names[i]]) {
                if (([englishName length] > 0 && [candidate compare:englishName options:options] == NSOrderedSame) ||
                    ([nativeName length] > 0 && [candidate compare:nativeName options:options] == NSOrderedSame)) {
                    return i;
                }
            }
        }
    }
    
    return NSNotFound;
}

// Adds "--language <code>" if the dropdown is visible and has a selection
- (void)addLanguageArgumentsTo:(NSMutableArray *)array {
    if ([_popupLanguage isHidden]) {
        return;
    }
    NSString *code = [[_popupLanguage selectedItem] representedObject];
    if ([code length] > 0) {
        [array addObject:@"--language"];
        [array addObject:code];
    }
}

- (IBAction)chooseOutputDirectory:(NSButton *)sender {
    NSOpenPanel* openDlg = [NSOpenPanel openPanel];
    [openDlg setCanChooseFiles:NO];
    [openDlg setAllowsMultipleSelection:NO];
    [openDlg setCanChooseDirectories:YES];
    [openDlg setCanCreateDirectories:YES];
    if ( [openDlg runModal] == NSModalResponseOK )
    {
        NSArray* urls = [openDlg URLs];
        for(int i = 0; i < [urls count]; i++ )
        {
            NSString* url = [[urls objectAtIndex:i] path];
            [_textOutputDirectory setStringValue:url];
        }
    }

}

char ** cArrayFromNSArray ( NSArray* array ){
   int i, count = (int)array.count;
   char **cargs = (char**) malloc(sizeof(char*) * (count + 1));
   for(i = 0; i < count; i++) {        //cargs is a pointer to 4 pointers to char
      NSString *s      = array[i];     //get a NSString
      const char *cstr = s.UTF8String; //get cstring
      int          len = (int)strlen(cstr); //get its length
      char  *cstr_copy = (char*) malloc(sizeof(char) * (len + 1));//allocate memory, + 1 for ending '\0'
      strcpy(cstr_copy, cstr);         //make a copy
      cargs[i] = cstr_copy;            //put the point in cargs
  }
  cargs[i] = NULL;
  return cargs;
}



@end
