/*****************************************************************************
 * VLCModernTheme.h: Shared modern macOS visual theme helpers
 *****************************************************************************
 * Copyright (C) 2026 VLC authors and VideoLAN
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston MA 02110-1301, USA.
 *****************************************************************************/

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, VLCModernIconWeight) {
    VLCModernIconWeightRegular = 0,
    VLCModernIconWeightMedium,
    VLCModernIconWeightSemibold,
};

@interface VLCModernPrimaryButtonCell : NSButtonCell
@property (nonatomic, assign) BOOL darkStyle;
@property (nonatomic, assign) BOOL hovered;
@property (nonatomic, copy, nullable) NSString *customTitle;
@end

@interface VLCModernTheme : NSObject

// Appearance detection
+ (BOOL)isDarkAppearance;
+ (BOOL)isDarkAppearanceForView:(nullable NSView *)view;

// Palette tokens
+ (NSColor *)accentColorForDark:(BOOL)dark;
+ (NSColor *)accentGradientStartForDark:(BOOL)dark;
+ (NSColor *)accentGradientEndForDark:(BOOL)dark;
+ (NSColor *)accentSoftFillForDark:(BOOL)dark;

+ (NSColor *)windowBackgroundColorForDark:(BOOL)dark;
+ (NSColor *)headerBackgroundColorForDark:(BOOL)dark;
+ (NSColor *)hairlineColorForDark:(BOOL)dark;

+ (NSColor *)iconTintColorForDark:(BOOL)dark;
+ (NSColor *)iconPressedTintColorForDark:(BOOL)dark;
+ (NSColor *)hoverPillColorForDark:(BOOL)dark;
+ (NSColor *)pressedPillColorForDark:(BOOL)dark;

// Icon renderers
+ (NSImage *)symbolImageNamed:(NSString *)symbolName
                    pointSize:(CGFloat)pointSize
                       weight:(VLCModernIconWeight)weight
                   canvasSize:(NSSize)canvasSize
                    tintColor:(NSColor *)tintColor
               backgroundFill:(nullable NSColor *)bgFill
                 cornerRadius:(CGFloat)cornerRadius;

+ (NSImage *)playHeroImagePaused:(BOOL)isPaused
                         pressed:(BOOL)pressed
                            dark:(BOOL)dark
                            size:(NSSize)size;

+ (nullable NSImage *)sidebarSymbolNamed:(NSString *)symbolName;

+ (NSImage *)dropzoneEmblemImageForDark:(BOOL)dark;

// Button styling & hover pills
+ (void)applyModernButtonStyling:(NSButton *)button
                            dark:(BOOL)dark
                    cornerRadius:(CGFloat)radius;

+ (void)setModernButton:(NSButton *)button
        activeHighlight:(BOOL)active
                   dark:(BOOL)dark;

+ (void)stylePrimaryPillButton:(NSButton *)button
                          dark:(BOOL)dark;

// Auto Layout constraint helpers
+ (void)updateHeightConstraintOfView:(NSView *)view toConstant:(CGFloat)constant;
+ (void)updateWidthConstraintOfView:(NSView *)view toConstant:(CGFloat)constant;

@end

NS_ASSUME_NONNULL_END
