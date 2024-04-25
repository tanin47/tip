//
//  EncryptorClass.m
//  test2
//
//  Created by Tanin Na Nakorn on 12/28/19.
//  Copyright © 2019 Tanin Na Nakorn. All rights reserved.
//

#import "Receiver.h"
#import "BaseTipper.h"
#import "ExternalTipper.h"
#import <AppKit/NSPasteboard.h>
#import <Cocoa/Cocoa.h>

@implementation Receiver

- (id)initWithTipper:(ExternalTipper *)tipper_ {
    if (self = [super init]) {
        self.tipper = tipper_;

        [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self
                                                           selector:@selector(setCurrentApplication:)
                                                               name:NSWorkspaceDidActivateApplicationNotification
                                                             object:nil];
        _currentApplication = [[NSWorkspace sharedWorkspace] frontmostApplication];
    }
    return self;
}

- (void)setCurrentApplication:(NSNotification *)notif {
    _currentApplication = [notif.userInfo objectForKey:NSWorkspaceApplicationKey];
}

- (NSString *)readInput:(NSPasteboard *)pboard userData:(NSString *)userData error:(NSString **)error {
    NSArray *classes = [NSArray arrayWithObject:[NSString class]];
    NSDictionary *options = [NSDictionary dictionary];

    if (![pboard canReadObjectForClasses:classes options:options]) {
        *error = @"Error: NSPasteboard can't give string.";
        return nil;
    }

    return [pboard stringForType:NSPasteboardTypeString];
}

- (void)openTips:(nonnull NSPasteboard *)pboard
        userData:(nonnull NSString *)userData
           error:(NSString *_Nullable *_Nonnull)error {
    NSString *input = [self readInput:pboard userData:userData error:error];

    if (!input) {
        return;
    }

    NSMutableArray<NSString *> *args = [NSMutableArray arrayWithObject:input];

    if (_currentApplication != nil) {
        [args addObject:@"--bundle-identifier"];
        [args addObject:_currentApplication.bundleIdentifier];
    }
    [self.tipper activateTip:args];
}

@end
