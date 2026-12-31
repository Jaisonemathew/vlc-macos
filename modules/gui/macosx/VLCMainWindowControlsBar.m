/*****************************************************************************
 * ControlsBar.m: MacOS X interface module
 *****************************************************************************
 * Copyright (C) 2012-2018 VLC authors and VideoLAN
 * $Id$
 *
 * Authors: Felix Paul Kühne <fkuehne -at- videolan -dot- org>
 *          David Fuhrmann <david dot fuhrmann at googlemail dot com>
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

#import "VLCControlsBarCommon.h"
#import "VLCMainWindowControlsBar.h"
#import "VLCMain.h"
#import "VLCCoreInteraction.h"
#import "VLCMainMenu.h"
#import "VLCPlaylist.h"
#import "CompatibilityFixes.h"
#import "VLCModernTheme.h"

/*****************************************************************************
 * VLCMainWindowControlsBar
 *
 *  Holds all specific outlets, actions and code for the main window controls bar.
 *****************************************************************************/

@interface VLCMainWindowControlsBar()
{
    NSImage * _repeatImage;
    NSImage * _pressedRepeatImage;
    NSImage * _repeatAllImage;
    NSImage * _pressedRepeatAllImage;
    NSImage * _repeatOneImage;
    NSImage * _pressedRepeatOneImage;
    NSImage * _shuffleImage;
    NSImage * _pressedShuffleImage;
    NSImage * _shuffleOnImage;
    NSImage * _pressedShuffleOnImage;

    BOOL _shuffle;
    BOOL _repeatOne;
    BOOL _repeatAll;
}

@end

@implementation VLCMainWindowControlsBar

- (void)awakeFromNib
{
    [super awakeFromNib];

    [self.stopButton setToolTip: _NS("Stop")];
    [[self.stopButton cell] accessibilitySetOverrideValue:[self.stopButton toolTip] forAttribute:NSAccessibilityDescriptionAttribute];

    [self.playlistButton setToolTip: _NS("Show/Hide Playlist")];
    [[self.playlistButton cell] accessibilitySetOverrideValue:[self.playlistButton toolTip] forAttribute:NSAccessibilityDescriptionAttribute];

    [self.repeatButton setToolTip: _NS("Repeat")];
    [[self.repeatButton cell] accessibilitySetOverrideValue:_NS("Change repeat mode. Modes: repeat one, repeat all and no repeat.") forAttribute:NSAccessibilityDescriptionAttribute];
    [[self.repeatButton cell] accessibilitySetOverrideValue:[self.repeatButton toolTip] forAttribute:NSAccessibilityTitleAttribute];

    [self.shuffleButton setToolTip: _NS("Shuffle")];
    [[self.shuffleButton cell] accessibilitySetOverrideValue:[self.shuffleButton toolTip] forAttribute:NSAccessibilityDescriptionAttribute];

    NSString *volumeTooltip = [NSString stringWithFormat:_NS("Volume: %i %%"), 100];
    [self.volumeSlider setToolTip: volumeTooltip];
    [[self.volumeSlider cell] accessibilitySetOverrideValue:_NS("Volume") forAttribute:NSAccessibilityDescriptionAttribute];
    
    [self.volumeDownButton setToolTip: _NS("Mute")];
    [[self.volumeDownButton cell] accessibilitySetOverrideValue:[self.volumeDownButton toolTip] forAttribute:NSAccessibilityDescriptionAttribute];
    
    [self.volumeUpButton setToolTip: _NS("Full Volume")];
    [[self.volumeUpButton cell] accessibilitySetOverrideValue:[self.volumeUpButton toolTip] forAttribute:NSAccessibilityDescriptionAttribute];

    [self.effectsButton setToolTip: _NS("Audio Effects")];
    [[self.effectsButton cell] accessibilitySetOverrideValue:_NS("Open Audio Effects window") forAttribute:NSAccessibilityDescriptionAttribute];
    [[self.effectsButton cell] accessibilitySetOverrideValue:[self.effectsButton toolTip] forAttribute:NSAccessibilityTitleAttribute];

    [VLCModernTheme updateHeightConstraintOfView:self.prevButton toConstant:32.0];
    [VLCModernTheme updateHeightConstraintOfView:self.nextButton toConstant:32.0];
    [VLCModernTheme updateHeightConstraintOfView:self.stopButton toConstant:32.0];
    [VLCModernTheme updateHeightConstraintOfView:self.playlistButton toConstant:32.0];
    [VLCModernTheme updateHeightConstraintOfView:self.repeatButton toConstant:32.0];
    [VLCModernTheme updateHeightConstraintOfView:self.shuffleButton toConstant:32.0];
    [VLCModernTheme updateHeightConstraintOfView:self.effectsButton toConstant:32.0];
    [VLCModernTheme updateHeightConstraintOfView:self.playlistButton.superview toConstant:32.0];
    [VLCModernTheme updateHeightConstraintOfView:self.effectsButton.superview toConstant:32.0];

    [VLCModernTheme updateHeightConstraintOfView:self.volumeDownButton toConstant:22.0];
    [VLCModernTheme updateHeightConstraintOfView:self.volumeUpButton toConstant:22.0];
    [VLCModernTheme updateWidthConstraintOfView:self.volumeSlider toConstant:72.0];

    if (!self.darkInterface) {
        [self setBrightButtonImageSet];
    } else {
        [self setDarkButtonImageSet];
    }

    BOOL b_mute = ![[VLCCoreInteraction sharedInstance] mute];
    [self.volumeSlider setEnabled: b_mute];
    [self.volumeSlider setMaxValue: [[VLCCoreInteraction sharedInstance] maxVolume]];
    [self.volumeSlider setDefaultValue: AOUT_VOLUME_DEFAULT];
    [self.volumeUpButton setEnabled: b_mute];
    [self updateVolumeMuteIcon];

    [[[VLCMain sharedInstance] playlist] playbackModeUpdated];
}

- (void)updateVolumeMuteIcon
{
    BOOL dark = self.darkInterface;
    BOOL isMuted = [[VLCCoreInteraction sharedInstance] mute];
    NSSize speakerSize = NSMakeSize(22.0, 22.0);
    NSColor *tint = isMuted ? [VLCModernTheme accentColorForDark:dark]
                            : [VLCModernTheme iconTintColorForDark:dark];
    NSColor *pressedTint = isMuted ? [VLCModernTheme accentGradientStartForDark:dark]
                                   : [VLCModernTheme iconPressedTintColorForDark:dark];
    NSString *symbol = isMuted ? @"speaker.slash.fill" : @"speaker.fill";

    [self.volumeDownButton setImage:[VLCModernTheme symbolImageNamed:symbol
                                                           pointSize:11.5
                                                              weight:VLCModernIconWeightMedium
                                                          canvasSize:speakerSize
                                                           tintColor:tint
                                                      backgroundFill:nil
                                                        cornerRadius:0]];
    [self.volumeDownButton setAlternateImage:[VLCModernTheme symbolImageNamed:symbol
                                                                    pointSize:11.5
                                                                       weight:VLCModernIconWeightMedium
                                                                   canvasSize:speakerSize
                                                                    tintColor:pressedTint
                                                               backgroundFill:nil
                                                                 cornerRadius:0]];
    [VLCModernTheme applyModernButtonStyling:self.volumeDownButton dark:dark cornerRadius:6.0];
    [VLCModernTheme setModernButton:self.volumeDownButton activeHighlight:isMuted dark:dark];
}

- (void)applyMainWindowIconsForDark:(BOOL)dark
{
    NSSize btnSize = NSMakeSize(30.0, 30.0);
    NSSize speakerSize = NSMakeSize(22.0, 22.0);
    NSColor *tint = [VLCModernTheme iconTintColorForDark:dark];
    NSColor *pressedTint = [VLCModernTheme iconPressedTintColorForDark:dark];
    NSColor *accent = [VLCModernTheme accentColorForDark:dark];
    NSColor *accentPressed = [VLCModernTheme accentGradientStartForDark:dark];

    [self.stopButton setImage:[VLCModernTheme symbolImageNamed:@"stop.fill"
                                                     pointSize:11.5
                                                        weight:VLCModernIconWeightMedium
                                                    canvasSize:btnSize
                                                     tintColor:tint
                                                backgroundFill:nil
                                                  cornerRadius:0]];
    [self.stopButton setAlternateImage:[VLCModernTheme symbolImageNamed:@"stop.fill"
                                                              pointSize:11.5
                                                                 weight:VLCModernIconWeightMedium
                                                             canvasSize:btnSize
                                                              tintColor:pressedTint
                                                         backgroundFill:nil
                                                           cornerRadius:0]];
    [VLCModernTheme applyModernButtonStyling:self.stopButton dark:dark cornerRadius:7.0];

    _repeatImage = [VLCModernTheme symbolImageNamed:@"repeat"
                                          pointSize:12.5
                                             weight:VLCModernIconWeightMedium
                                         canvasSize:btnSize
                                          tintColor:tint
                                     backgroundFill:nil
                                       cornerRadius:0];
    _pressedRepeatImage = [VLCModernTheme symbolImageNamed:@"repeat"
                                                 pointSize:12.5
                                                    weight:VLCModernIconWeightMedium
                                                canvasSize:btnSize
                                                 tintColor:pressedTint
                                            backgroundFill:nil
                                              cornerRadius:0];
    _repeatAllImage = [VLCModernTheme symbolImageNamed:@"repeat"
                                             pointSize:12.5
                                                weight:VLCModernIconWeightSemibold
                                            canvasSize:btnSize
                                             tintColor:accent
                                        backgroundFill:nil
                                          cornerRadius:0];
    _pressedRepeatAllImage = [VLCModernTheme symbolImageNamed:@"repeat"
                                                    pointSize:12.5
                                                       weight:VLCModernIconWeightSemibold
                                                   canvasSize:btnSize
                                                    tintColor:accentPressed
                                               backgroundFill:nil
                                                 cornerRadius:0];
    _repeatOneImage = [VLCModernTheme symbolImageNamed:@"repeat.1"
                                             pointSize:12.5
                                                weight:VLCModernIconWeightSemibold
                                            canvasSize:btnSize
                                             tintColor:accent
                                        backgroundFill:nil
                                          cornerRadius:0];
    _pressedRepeatOneImage = [VLCModernTheme symbolImageNamed:@"repeat.1"
                                                    pointSize:12.5
                                                       weight:VLCModernIconWeightSemibold
                                                   canvasSize:btnSize
                                                    tintColor:accentPressed
                                               backgroundFill:nil
                                                 cornerRadius:0];

    _shuffleImage = [VLCModernTheme symbolImageNamed:@"shuffle"
                                           pointSize:12.5
                                              weight:VLCModernIconWeightMedium
                                          canvasSize:btnSize
                                           tintColor:tint
                                      backgroundFill:nil
                                        cornerRadius:0];
    _pressedShuffleImage = [VLCModernTheme symbolImageNamed:@"shuffle"
                                                  pointSize:12.5
                                                     weight:VLCModernIconWeightMedium
                                                 canvasSize:btnSize
                                                  tintColor:pressedTint
                                             backgroundFill:nil
                                               cornerRadius:0];
    _shuffleOnImage = [VLCModernTheme symbolImageNamed:@"shuffle"
                                             pointSize:12.5
                                                weight:VLCModernIconWeightSemibold
                                            canvasSize:btnSize
                                             tintColor:accent
                                        backgroundFill:nil
                                          cornerRadius:0];
    _pressedShuffleOnImage = [VLCModernTheme symbolImageNamed:@"shuffle"
                                                    pointSize:12.5
                                                       weight:VLCModernIconWeightSemibold
                                                   canvasSize:btnSize
                                                    tintColor:accentPressed
                                               backgroundFill:nil
                                                 cornerRadius:0];

    [VLCModernTheme applyModernButtonStyling:self.repeatButton dark:dark cornerRadius:7.0];
    [VLCModernTheme applyModernButtonStyling:self.shuffleButton dark:dark cornerRadius:7.0];

    [self.volumeUpButton setImage:[VLCModernTheme symbolImageNamed:@"speaker.wave.3.fill"
                                                         pointSize:11.5
                                                            weight:VLCModernIconWeightMedium
                                                        canvasSize:speakerSize
                                                         tintColor:tint
                                                    backgroundFill:nil
                                                      cornerRadius:0]];
    [self.volumeUpButton setAlternateImage:[VLCModernTheme symbolImageNamed:@"speaker.wave.3.fill"
                                                                  pointSize:11.5
                                                                     weight:VLCModernIconWeightMedium
                                                                 canvasSize:speakerSize
                                                                  tintColor:pressedTint
                                                             backgroundFill:nil
                                                               cornerRadius:0]];
    [VLCModernTheme applyModernButtonStyling:self.volumeUpButton dark:dark cornerRadius:6.0];
    [self.volumeSlider setUsesBrightArtwork:!dark];
    [self.volumeSlider setNeedsDisplay:YES];

    [self.effectsButton setImage:[VLCModernTheme symbolImageNamed:@"slider.horizontal.3"
                                                        pointSize:13.0
                                                           weight:VLCModernIconWeightMedium
                                                       canvasSize:btnSize
                                                        tintColor:tint
                                                   backgroundFill:nil
                                                     cornerRadius:0]];
    [self.effectsButton setAlternateImage:[VLCModernTheme symbolImageNamed:@"slider.horizontal.3"
                                                                 pointSize:13.0
                                                                    weight:VLCModernIconWeightMedium
                                                                canvasSize:btnSize
                                                                 tintColor:pressedTint
                                                            backgroundFill:nil
                                                              cornerRadius:0]];
    [VLCModernTheme applyModernButtonStyling:self.effectsButton dark:dark cornerRadius:7.0];

    [self.fullscreenButton setImage:[VLCModernTheme symbolImageNamed:@"arrow.up.left.and.arrow.down.right"
                                                           pointSize:12.5
                                                              weight:VLCModernIconWeightMedium
                                                          canvasSize:btnSize
                                                           tintColor:tint
                                                      backgroundFill:nil
                                                        cornerRadius:0]];
    [self.fullscreenButton setAlternateImage:[VLCModernTheme symbolImageNamed:@"arrow.up.left.and.arrow.down.right"
                                                                    pointSize:12.5
                                                                       weight:VLCModernIconWeightMedium
                                                                   canvasSize:btnSize
                                                                    tintColor:pressedTint
                                                               backgroundFill:nil
                                                                 cornerRadius:0]];
    [VLCModernTheme applyModernButtonStyling:self.fullscreenButton dark:dark cornerRadius:7.0];

    [self.prevButton setImage:[VLCModernTheme symbolImageNamed:@"backward.end.fill"
                                                     pointSize:13.0
                                                        weight:VLCModernIconWeightMedium
                                                    canvasSize:btnSize
                                                     tintColor:tint
                                                backgroundFill:nil
                                                  cornerRadius:0]];
    [self.prevButton setAlternateImage:[VLCModernTheme symbolImageNamed:@"backward.end.fill"
                                                              pointSize:13.0
                                                                 weight:VLCModernIconWeightMedium
                                                             canvasSize:btnSize
                                                              tintColor:pressedTint
                                                         backgroundFill:nil
                                                           cornerRadius:0]];
    [VLCModernTheme applyModernButtonStyling:self.prevButton dark:dark cornerRadius:7.0];

    [self.nextButton setImage:[VLCModernTheme symbolImageNamed:@"forward.end.fill"
                                                     pointSize:13.0
                                                        weight:VLCModernIconWeightMedium
                                                    canvasSize:btnSize
                                                     tintColor:tint
                                                backgroundFill:nil
                                                  cornerRadius:0]];
    [self.nextButton setAlternateImage:[VLCModernTheme symbolImageNamed:@"forward.end.fill"
                                                              pointSize:13.0
                                                                 weight:VLCModernIconWeightMedium
                                                             canvasSize:btnSize
                                                              tintColor:pressedTint
                                                         backgroundFill:nil
                                                           cornerRadius:0]];
    [VLCModernTheme applyModernButtonStyling:self.nextButton dark:dark cornerRadius:7.0];

    [self.playlistButton setImage:[VLCModernTheme symbolImageNamed:@"list.bullet"
                                                         pointSize:13.5
                                                            weight:VLCModernIconWeightMedium
                                                        canvasSize:btnSize
                                                         tintColor:tint
                                                    backgroundFill:nil
                                                      cornerRadius:0]];
    [self.playlistButton setAlternateImage:[VLCModernTheme symbolImageNamed:@"list.bullet"
                                                                  pointSize:13.5
                                                                     weight:VLCModernIconWeightMedium
                                                                 canvasSize:btnSize
                                                                  tintColor:pressedTint
                                                             backgroundFill:nil
                                                               cornerRadius:0]];
    [VLCModernTheme applyModernButtonStyling:self.playlistButton dark:dark cornerRadius:7.0];

    [self updatePlaymodeButtonImages];
    [self setupJumpButtons:NO];
    [self setupPlaymodeButtons:NO];
    [self setupEffectsButton:NO];
    [self updateVolumeMuteIcon];
}

- (void)setBrightButtonImageSet
{
    [super setBrightButtonImageSet];
    [self applyMainWindowIconsForDark:NO];
}

- (void)setDarkButtonImageSet
{
    [super setDarkButtonImageSet];
    [self applyMainWindowIconsForDark:YES];
}

- (void)updatePlaymodeButtonImages
{
    BOOL dark = self.darkInterface;
    if (_shuffle) {
        self.shuffleButton.image = _shuffleOnImage;
        self.shuffleButton.alternateImage = _pressedShuffleOnImage;
    } else {
        self.shuffleButton.image = _shuffleImage;
        self.shuffleButton.alternateImage = _pressedShuffleImage;
    }
    [VLCModernTheme setModernButton:self.shuffleButton activeHighlight:_shuffle dark:dark];

    if (_repeatOne) {
        self.repeatButton.image = _repeatOneImage;
        self.repeatButton.alternateImage = _pressedRepeatOneImage;
    } else if (_repeatAll) {
        self.repeatButton.image = _repeatAllImage;
        self.repeatButton.alternateImage = _pressedRepeatAllImage;
    } else {
        self.repeatButton.image = _repeatImage;
        self.repeatButton.alternateImage = _pressedRepeatImage;
    }
    [VLCModernTheme setModernButton:self.repeatButton activeHighlight:(_repeatOne || _repeatAll) dark:dark];
}

#pragma mark -
#pragma mark interface customization

- (void)hideButtonWithConstraint:(NSLayoutConstraint *)constraint animation:(BOOL)animation
{
    NSAssert([constraint.firstItem isKindOfClass:[NSButton class]], @"Constraint must be for NSButton object");

    NSLayoutConstraint *animatedConstraint = animation ? constraint.animator : constraint;
    animatedConstraint.constant = 0;
}

- (void)showButtonWithConstraint:(NSLayoutConstraint *)constraint animation:(BOOL)animation
{
    NSAssert([constraint.firstItem isKindOfClass:[NSButton class]], @"Constraint must be for NSButton object");

    NSLayoutConstraint *animatedConstraint = animation ? constraint.animator : constraint;
    animatedConstraint.constant = ((NSButton *)constraint.firstItem).image.size.width;
}

- (void)setupEffectsButton:(BOOL)withAnimation
{
    if (var_InheritBool(getIntf(), "macosx-show-effects-button"))
        [self addEffectsButton:withAnimation];
    else
        [self removeEffectsButton:withAnimation];
}

- (void)addEffectsButton:(BOOL)withAnimation
{
    [NSAnimationContext beginGrouping];
    [self showButtonWithConstraint:self.effectsButtonWidthConstraint animation:withAnimation];
    [NSAnimationContext endGrouping];
}

- (void)removeEffectsButton:(BOOL)withAnimation
{
    [NSAnimationContext beginGrouping];
    [self hideButtonWithConstraint:self.effectsButtonWidthConstraint animation:withAnimation];
    [NSAnimationContext endGrouping];
}

- (void)setupJumpButtons:(BOOL)withAnimation
{
    if (var_InheritBool(getIntf(), "macosx-show-playback-buttons"))
        [self addJumpButtons:withAnimation];
    else
        [self removeJumpButtons:withAnimation];
}

- (void)addJumpButtons:(BOOL)withAnimation
{
    [NSAnimationContext beginGrouping];
    [self showButtonWithConstraint:self.prevButtonWidthConstraint animation:withAnimation];
    [self showButtonWithConstraint:self.nextButtonWidthConstraint animation:withAnimation];

    BOOL dark = self.darkInterface;
    NSSize btnSize = NSMakeSize(30.0, 30.0);
    NSColor *tint = [VLCModernTheme iconTintColorForDark:dark];
    NSColor *pressedTint = [VLCModernTheme iconPressedTintColorForDark:dark];

    id backwardButton = withAnimation ? self.backwardButton.animator : self.backwardButton;
    id forwardButton = withAnimation ? self.forwardButton.animator : self.forwardButton;
    [forwardButton setImage:[VLCModernTheme symbolImageNamed:@"forward.fill"
                                                    pointSize:13.0
                                                       weight:VLCModernIconWeightMedium
                                                   canvasSize:btnSize
                                                    tintColor:tint
                                               backgroundFill:nil
                                                 cornerRadius:0]];
    [forwardButton setAlternateImage:[VLCModernTheme symbolImageNamed:@"forward.fill"
                                                             pointSize:13.0
                                                                weight:VLCModernIconWeightMedium
                                                            canvasSize:btnSize
                                                             tintColor:pressedTint
                                                        backgroundFill:nil
                                                          cornerRadius:0]];
    [backwardButton setImage:[VLCModernTheme symbolImageNamed:@"backward.fill"
                                                     pointSize:13.0
                                                        weight:VLCModernIconWeightMedium
                                                    canvasSize:btnSize
                                                     tintColor:tint
                                                backgroundFill:nil
                                                  cornerRadius:0]];
    [backwardButton setAlternateImage:[VLCModernTheme symbolImageNamed:@"backward.fill"
                                                              pointSize:13.0
                                                                 weight:VLCModernIconWeightMedium
                                                             canvasSize:btnSize
                                                              tintColor:pressedTint
                                                         backgroundFill:nil
                                                           cornerRadius:0]];
    [NSAnimationContext endGrouping];

    [self toggleForwardBackwardMode: YES];
}

- (void)removeJumpButtons:(BOOL)withAnimation
{
    [NSAnimationContext beginGrouping];
    [self hideButtonWithConstraint:self.prevButtonWidthConstraint animation:withAnimation];
    [self hideButtonWithConstraint:self.nextButtonWidthConstraint animation:withAnimation];

    BOOL dark = self.darkInterface;
    NSSize btnSize = NSMakeSize(30.0, 30.0);
    NSColor *tint = [VLCModernTheme iconTintColorForDark:dark];
    NSColor *pressedTint = [VLCModernTheme iconPressedTintColorForDark:dark];

    id backwardButton = withAnimation ? self.backwardButton.animator : self.backwardButton;
    id forwardButton = withAnimation ? self.forwardButton.animator : self.forwardButton;
    [forwardButton setImage:[VLCModernTheme symbolImageNamed:@"forward.end.fill"
                                                    pointSize:13.0
                                                       weight:VLCModernIconWeightMedium
                                                   canvasSize:btnSize
                                                    tintColor:tint
                                               backgroundFill:nil
                                                 cornerRadius:0]];
    [forwardButton setAlternateImage:[VLCModernTheme symbolImageNamed:@"forward.end.fill"
                                                             pointSize:13.0
                                                                weight:VLCModernIconWeightMedium
                                                            canvasSize:btnSize
                                                             tintColor:pressedTint
                                                        backgroundFill:nil
                                                          cornerRadius:0]];
    [backwardButton setImage:[VLCModernTheme symbolImageNamed:@"backward.end.fill"
                                                     pointSize:13.0
                                                        weight:VLCModernIconWeightMedium
                                                    canvasSize:btnSize
                                                     tintColor:tint
                                                backgroundFill:nil
                                                  cornerRadius:0]];
    [backwardButton setAlternateImage:[VLCModernTheme symbolImageNamed:@"backward.end.fill"
                                                              pointSize:13.0
                                                                 weight:VLCModernIconWeightMedium
                                                             canvasSize:btnSize
                                                              tintColor:pressedTint
                                                         backgroundFill:nil
                                                           cornerRadius:0]];
    [NSAnimationContext endGrouping];

    [self toggleForwardBackwardMode: NO];
}

- (void)setupPlaymodeButtons:(BOOL)withAnimation
{
    if (var_InheritBool(getIntf(), "macosx-show-playmode-buttons"))
        [self addPlaymodeButtons:withAnimation];
    else
        [self removePlaymodeButtons:withAnimation];
}

- (void)addPlaymodeButtons:(BOOL)withAnimation
{
    [NSAnimationContext beginGrouping];
    [self showButtonWithConstraint:self.repeatButtonWidthConstraint animation:withAnimation];
    [self showButtonWithConstraint:self.shuffleButtonWidthConstraint animation:withAnimation];
    [NSAnimationContext endGrouping];
}

- (void)removePlaymodeButtons:(BOOL)withAnimation
{
    [NSAnimationContext beginGrouping];
    [self hideButtonWithConstraint:self.repeatButtonWidthConstraint animation:withAnimation];
    [self hideButtonWithConstraint:self.shuffleButtonWidthConstraint animation:withAnimation];
    [NSAnimationContext endGrouping];
}

#pragma mark -
#pragma mark Extra button actions

- (IBAction)stop:(id)sender
{
    [[VLCCoreInteraction sharedInstance] stop];
}

// dynamically created next / prev buttons
- (IBAction)prev:(id)sender
{
    [[VLCCoreInteraction sharedInstance] previous];
}

- (IBAction)next:(id)sender
{
    [[VLCCoreInteraction sharedInstance] next];
}

- (void)setRepeatOne
{
    [self.repeatButton setImage: _repeatOneImage];
    [self.repeatButton setAlternateImage: _pressedRepeatOneImage];
    _repeatOne = YES;
    _repeatAll = NO;
    [VLCModernTheme setModernButton:self.repeatButton activeHighlight:YES dark:self.darkInterface];
}

- (void)setRepeatAll
{
    [self.repeatButton setImage: _repeatAllImage];
    [self.repeatButton setAlternateImage: _pressedRepeatAllImage];
    _repeatOne = NO;
    _repeatAll = YES;
    [VLCModernTheme setModernButton:self.repeatButton activeHighlight:YES dark:self.darkInterface];
}

- (void)setRepeatOff
{
    [self.repeatButton setImage: _repeatImage];
    [self.repeatButton setAlternateImage: _pressedRepeatImage];
    _repeatOne = NO;
    _repeatAll = NO;
    [VLCModernTheme setModernButton:self.repeatButton activeHighlight:NO dark:self.darkInterface];
}

- (IBAction)repeat:(id)sender
{
    vlc_value_t looping,repeating;
    intf_thread_t * p_intf = getIntf();
    playlist_t * p_playlist = pl_Get(p_intf);

    var_Get(p_playlist, "repeat", &repeating);
    var_Get(p_playlist, "loop", &looping);

    if (!repeating.b_bool && !looping.b_bool) {
        /* was: no repeating at all, switching to Repeat One */
        [[VLCCoreInteraction sharedInstance] repeatOne];
        [self setRepeatOne];
    }
    else if (repeating.b_bool && !looping.b_bool) {
        /* was: Repeat One, switching to Repeat All */
        [[VLCCoreInteraction sharedInstance] repeatAll];
        [self setRepeatAll];
    } else {
        /* was: Repeat All or bug in VLC, switching to Repeat Off */
        [[VLCCoreInteraction sharedInstance] repeatOff];
        [self setRepeatOff];
    }
}

- (void)setShuffle
{
    bool b_value;
    playlist_t *p_playlist = pl_Get(getIntf());
    b_value = var_GetBool(p_playlist, "random");

    if (b_value) {
        _shuffle = YES;
        [self.shuffleButton setImage: _shuffleOnImage];
        [self.shuffleButton setAlternateImage: _pressedShuffleOnImage];
    } else {
        _shuffle = NO;
        [self.shuffleButton setImage: _shuffleImage];
        [self.shuffleButton setAlternateImage: _pressedShuffleImage];
    }
    [VLCModernTheme setModernButton:self.shuffleButton activeHighlight:_shuffle dark:self.darkInterface];
}

- (IBAction)shuffle:(id)sender
{
    [[VLCCoreInteraction sharedInstance] shuffle];
    [self setShuffle];
}

- (IBAction)togglePlaylist:(id)sender
{
    [[[VLCMain sharedInstance] mainWindow] changePlaylistState: psUserEvent];
}

- (IBAction)volumeAction:(id)sender
{
    if (sender == self.volumeSlider)
        [[VLCCoreInteraction sharedInstance] setVolume: [sender intValue]];
    else if (sender == self.volumeDownButton)
        [[VLCCoreInteraction sharedInstance] toggleMute];
    else
        [[VLCCoreInteraction sharedInstance] setVolume: AOUT_VOLUME_MAX];
}

- (IBAction)effects:(id)sender
{
    [[[VLCMain sharedInstance] mainMenu] showAudioEffects: sender];
}

#pragma mark -
#pragma mark Extra updaters

- (void)updateVolumeSlider
{
    int i_volume = [[VLCCoreInteraction sharedInstance] volume];
    BOOL b_muted = [[VLCCoreInteraction sharedInstance] mute];

    if (b_muted)
        i_volume = 0;

    [self.volumeSlider setIntValue: i_volume];

    i_volume = (i_volume * 200) / AOUT_VOLUME_MAX;
    NSString *volumeTooltip = [NSString stringWithFormat:_NS("Volume: %i %%"), i_volume];
    [self.volumeSlider setToolTip:volumeTooltip];

    [self.volumeSlider setEnabled: !b_muted];
    [self.volumeUpButton setEnabled: !b_muted];
    [self updateVolumeMuteIcon];
}

- (void)updateControls
{
    [super updateControls];

    bool b_input = false;
    bool b_seekable = false;
    bool b_plmul = false;
    bool b_control = false;
    bool b_chapters = false;

    playlist_t * p_playlist = pl_Get(getIntf());

    PL_LOCK;
    b_plmul = playlist_CurrentSize(p_playlist) > 1;
    PL_UNLOCK;

    input_thread_t * p_input = playlist_CurrentInput(p_playlist);
    if ((b_input = (p_input != NULL))) {
        /* seekable streams */
        b_seekable = var_GetBool(p_input, "can-seek");

        /* check whether slow/fast motion is possible */
        b_control = var_GetBool(p_input, "can-rate");

        /* chapters & titles */
        //FIXME! b_chapters = p_input->stream.i_area_nb > 1;

        vlc_object_release(p_input);
    }

    [self.stopButton setEnabled: b_input];
    [self.prevButton setEnabled: (b_seekable || b_plmul || b_chapters)];
    [self.nextButton setEnabled: (b_seekable || b_plmul || b_chapters)];

    [[[VLCMain sharedInstance] mainMenu] setRateControlsEnabled: b_control];
}

@end
