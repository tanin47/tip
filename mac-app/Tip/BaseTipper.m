//
//  Tipper.m
//  Tip
//
//  Created by Tanin Na Nakorn on 5/30/20.
//  Copyright © 2020 Tanin Na Nakorn. All rights reserved.
//

#import "BaseTipper.h"
#import "Tip-Swift.h"
#import <Foundation/Foundation.h>

@implementation BaseTipper

- (instancetype)init {
    self = [super init];
    if (self) {
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(popoverWillClose:)
                                                     name:NSPopoverWillCloseNotification
                                                   object:nil];
    }
    return self;
}

- (void)popoverWillClose:(NSNotification *)notification {
    if (_continuous == false) {
        [NSApp hide:nil];
        [self.window close];
    }
    _continuous = false;
}

- (void)activateTip:(NSArray<NSString *> *)args {
    NSArray<TipItem *> *items;

    @try {
        items = [self makeTip:args];
    } @catch (NSException *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
          NSString *message = [NSString stringWithFormat:@"Error: %@ %@", error, [error userInfo]];
          [self logMessageForType:OS_LOG_TYPE_ERROR message:message];
          NSError *nsError = [self convertExceptionToError:error];
          [self.contentViewController updateError:nsError];
          [self showPopover];
        });
        return;
    }

    dispatch_async(dispatch_get_main_queue(), ^{
      @try {
          [self.contentViewController updateWith:items];

          if (items.count == 0 && self.continuous == true) {
              self.continuous = false;
              [NSApp hide:nil];
              return;
          }

          [self showPopover];
      } @catch (NSException *error) {
          NSString *message = [NSString stringWithFormat:@"Error: %@ %@", error, [error userInfo]];
          [self logMessageForType:OS_LOG_TYPE_ERROR message:message];
          NSError *nsError = [self convertExceptionToError:error];
          [self.contentViewController updateError:nsError];
          [self showPopover];
      }
    });
}

- (NSArray<TipItem *> *)makeTip:(NSArray<NSString *> *)args {
    [NSException raise:@"NotImplementedException" format:@"makeTip is not implemented"];
    return nil;
}

- (void)showPopover {
    NSPoint loc;
    if (self.continuous && self.window != nil) {
        loc = self.window.frame.origin;
    } else {
        loc = [NSEvent mouseLocation];
        loc = NSMakePoint(loc.x, loc.y - 10);
    }

    self.window = [[NSWindow alloc] initWithContentRect:NSMakeRect(loc.x, loc.y, 1, 1)
                                              styleMask:NSWindowStyleMaskBorderless
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
    [self.window setReleasedWhenClosed:false];
    [self.window setBackgroundColor:[NSColor colorWithRed:0 green:0 blue:0 alpha:0]];
    [self.window makeKeyAndOrderFront:NSApp];

    self.popover = [[NSPopover alloc] init];
    self.popover.behavior = NSPopoverBehaviorTransient;
    self.popover.animates = YES;
    self.popover.contentViewController = self.contentViewController;
    [self.popover showRelativeToRect:self.window.contentView.bounds
                              ofView:self.window.contentView
                       preferredEdge:NSMinYEdge];
}

- (void)logMessageForType:(os_log_type_t)type message:(NSString *)msg {
    if (msg != nil && [msg length] != 0) {
        os_log_with_type(self.logger, type, "%@", msg);
    }
}

- (NSError *)convertExceptionToError:(NSException *)exception {
    return [NSError errorWithDomain:exception.name
                               code:0
                           userInfo:@{
                               NSUnderlyingErrorKey : exception,
                               NSDebugDescriptionErrorKey : exception.userInfo != nil ? exception.userInfo : @{},
                               NSLocalizedFailureReasonErrorKey : exception.reason != nil ? exception.reason : @""
                           }];
}

- (os_log_t)logger {
    os_log_t logger = os_log_create("tanin.tip", "BaseTipper");
    return logger;
}

@end
