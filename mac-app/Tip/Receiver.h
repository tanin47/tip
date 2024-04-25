//
//  EncryptorClass.h
//  test2
//
//  Created by Tanin Na Nakorn on 12/28/19.
//  Copyright © 2019 Tanin Na Nakorn. All rights reserved.
//

#import "ExternalTipper.h"
#import <Cocoa/Cocoa.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface Receiver : NSObject

@property ExternalTipper *tipper;
@property(nonatomic) NSRunningApplication *currentApplication;

- (id)initWithTipper:(ExternalTipper *)tipper_;
- (void)openTips:(nonnull NSPasteboard *)pboard
        userData:(nonnull NSString *)userData
           error:(NSString *_Nullable *_Nonnull)error;

@end

NS_ASSUME_NONNULL_END
