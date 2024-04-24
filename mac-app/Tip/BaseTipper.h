//
//  Tipper.h
//  tip
//
//  Created by Tanin Na Nakorn on 12/29/19.
//  Copyright © 2019 Tanin Na Nakorn. All rights reserved.
//

#import <Foundation/Foundation.h>
#import <OSLog/OSLog.h>
#import "TipTableController.h"
#import "NoticeController.h"
#import "TipItem.h"
#import "Tipper.h"

NS_ASSUME_NONNULL_BEGIN

@interface BaseTipper: NSObject<Tipper>

@property (nonatomic) TipTableController* tipTableController;
@property (nonatomic) NoticeController* noticeController;
@property (nonatomic, strong, nullable) NSWindow* window;
@property (nonatomic, strong, nullable) NSPopover* popover;
@property (nonatomic, strong, nonnull) os_log_t logger;

@property BOOL continuous;

- (NSArray<TipItem *> *) makeTip: (NSArray<NSString*>*) args;

- (void) activateTip:(NSArray<NSString*>*) args;

- (void) logMessageForType: (os_log_type_t) type message:(NSString*) msg;
@end

NS_ASSUME_NONNULL_END
