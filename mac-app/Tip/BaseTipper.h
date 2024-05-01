//
//  Tipper.h
//  tip
//
//  Created by Tanin Na Nakorn on 12/29/19.
//  Copyright © 2019 Tanin Na Nakorn. All rights reserved.
//

#import "NoticeController.h"
#import "TipItem.h"
#import "TipTableController.h"
#import "Tipper.h"
#import <Foundation/Foundation.h>
#import <OSLog/OSLog.h>

NS_ASSUME_NONNULL_BEGIN

@class TipTableViewController;

@interface BaseTipper : NSObject <Tipper>

@property(nonatomic) NoticeController *noticeController;
@property(nonatomic, strong, nullable) NSWindow *window;
@property(nonatomic, strong, nullable) NSPopover *popover;
@property(nonatomic, strong) os_log_t logger;
@property(nonatomic) TipTableViewController *contentViewController;

@property BOOL continuous;

- (NSArray<TipItem *> *)makeTip:(NSArray<NSString *> *)args;

- (void)activateTip:(NSArray<NSString *> *)args;

- (void)logMessageForType:(os_log_type_t)type message:(NSString *)msg;
@end

NS_ASSUME_NONNULL_END
