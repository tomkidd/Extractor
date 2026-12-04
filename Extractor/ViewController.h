//
//  ViewController.h
//  Extractor
//
//  Created by Tom Kidd on 1/21/22.
//

#import <Cocoa/Cocoa.h>
#include <iostream>
#include <sstream>

@interface ViewController : NSViewController

@property IBOutlet NSTextView *textOutput;
@property (weak) IBOutlet NSTextField *textInputFile;
@property (weak) IBOutlet NSTextField *textOutputDirectory;
@property (weak) IBOutlet NSTextField *textLink;
@property (weak) IBOutlet NSTextField *labelLanguage;
@property (weak) IBOutlet NSPopUpButton *popupLanguage;

int cli_main(int argc, char * argv[]);

@end

