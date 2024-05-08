//
//  TipItem.h
//  test2
//
//  Created by Tanin Na Nakorn on 12/28/19.
//  Copyright © 2019 Tanin Na Nakorn. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, TipItemType) {
    TipItemTypeInfo,
    TipItemTypeText,
    TipItemTypeUrl,
    TipItemTypeExecute
} NS_SWIFT_NAME(TipItemType);

typedef NS_ENUM(NSUInteger, TipItemInfoViewAction) {
    TipItemInfoViewActionNone,
    TipItemInfoViewActionOpenConsole,
    TipItemInfoViewActionOpenProviderInstruction
} NS_SWIFT_NAME(TipItemInfoViewAction);

@interface TipItem : NSObject

@property TipItemType type;
@property TipItemInfoViewAction infoAction;
@property NSString *label;
@property NSString *value;
@property NSArray<NSString *> *args;
@property BOOL autoExecuteIfFirst;

@end

NS_ASSUME_NONNULL_END
