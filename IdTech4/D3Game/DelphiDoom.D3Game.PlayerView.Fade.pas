{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the fade of the view of the player        }
{                                                                              }
{  Port of Doom 3 (id Software): game\PlayerView.cpp (the members fadeColor,   }
{  fadeToColor, fadeFromColor, fadeRate and fadeTime of idPlayerView, Fade,    }
{  Flash, ScreenFade and their part of Save and Restore). The quad of          }
{  ScreenFade (SetColor4 and DrawStretchPic of _white) is the colour the       }
{  caller reads: there is no render system in the game.                        }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerView.Fade;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec4, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The fade of the view of idPlayerView: <c>Fade</c> starts it (level transitions, <c>trigger_fade</c>, the
  ///   <c>fadeIn</c>, <c>fadeOut</c> and <c>fadeTo</c> of the scripts), <c>Flash</c> fades from white to nothing,
  ///   <c>ScreenFade</c> moves it on at every drawn view. The times are <c>gameLocal.realClientTime</c>, the time of
  ///   the game in single player.
  /// </summary>
  TD3PlayerViewFade = class
  strict private
    FFadeColor: TIdVec4;
    FFadeToColor: TIdVec4;
    FFadeFromColor: TIdVec4;
    FFadeRate: Single;
    FFadeTime: Integer;
    FFades: Integer;
    FFlashes: Integer;
    FCoveredViews: Integer;
  public
    /// <summary>
    ///   idPlayerView::Fade: towards <c>AColor</c> (its alpha is 0 or 1 in the original) in <c>ATime</c> ms from now;
    ///   from the colour of the fade in progress, else from black with the alpha opposite to the one of the colour. A
    ///   time of 0 or less is the colour at once.
    /// </summary>
    procedure Fade(const AColor: TIdVec4; const ATime, ARealClientTime: Integer);
    /// <summary>
    ///   idPlayerView::Flash: from white to nothing in <c>ATime</c> ms. The colour is not used, as in the original
    ///   (it always flashes white).
    /// </summary>
    procedure Flash(const AColor: TIdVec4; const ATime, ARealClientTime: Integer);
    /// <summary>
    ///   idPlayerView::ScreenFade: the colour of this view; the fade ends when it has reached a colour with no alpha.
    ///   True when the original draws the quad (an alpha that is not 0).
    /// </summary>
    function ScreenFade(const ARealClientTime: Integer): Boolean;
    /// <summary>fadeColor: the colour of the last view</summary>
    property FadeColor: TIdVec4 read FFadeColor;
    /// <summary>fadeToColor</summary>
    property FadeToColor: TIdVec4 read FFadeToColor;
    /// <summary>fadeFromColor</summary>
    property FadeFromColor: TIdVec4 read FFadeFromColor;
    /// <summary>fadeRate: 1 / the time of the fade, 0 for a fade at once</summary>
    property FadeRate: Single read FFadeRate;
    /// <summary>fadeTime: the end of the fade in progress, 0 for none</summary>
    property FadeTime: Integer read FFadeTime;
    /// <summary>The calls of Fade, Flash not counted (a count for the summaries)</summary>
    property Fades: Integer read FFades;
    /// <summary>The calls of Flash (a count for the summaries)</summary>
    property Flashes: Integer read FFlashes;
    /// <summary>The views ScreenFade covered with a colour (a count for the summaries)</summary>
    property CoveredViews: Integer read FCoveredViews;
    /// <summary>
    ///   The part of idPlayerView::Save: fadeColor, fadeToColor, fadeFromColor, fadeRate, fadeTime, then the three
    ///   counts of the port
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

procedure TD3PlayerViewFade.Fade(const AColor: TIdVec4; const ATime, ARealClientTime: Integer);
var
  LTime: Integer;
begin
  Inc(FFades);
  if FFadeTime = 0 then
    FFadeFromColor := TIdVec4.Create(0.0, 0.0, 0.0, 1.0 - AColor.W)
  else
    FFadeFromColor := FFadeColor;
  FFadeToColor := AColor;

  LTime := ATime;
  if LTime <= 0 then
  begin
    FFadeRate := 0;
    LTime := 0;
    FFadeColor := FFadeToColor;
  end
  else
    FFadeRate := 1.0 / LTime;

  if (ARealClientTime = 0) and (LTime = 0) then
    FFadeTime := 1
  else
    FFadeTime := ARealClientTime + LTime;
end;

procedure TD3PlayerViewFade.Flash(const AColor: TIdVec4; const ATime, ARealClientTime: Integer);
begin
  Fade(TIdVec4.Create(0.0, 0.0, 0.0, 0.0), ATime, ARealClientTime);
  // Fade counted the flash
  Dec(FFades);
  Inc(FFlashes);
  FFadeFromColor := TIdVec4.Create(1.0, 1.0, 1.0, 1.0);
end;

function TD3PlayerViewFade.ScreenFade(const ARealClientTime: Integer): Boolean;
var
  LMsec: Integer;
  LFraction: Single;
begin
  Result := False;
  if FFadeTime = 0 then
    Exit;

  LMsec := FFadeTime - ARealClientTime;
  if LMsec <= 0 then
  begin
    FFadeColor := FFadeToColor;
    if FFadeColor.W = 0.0 then
      FFadeTime := 0;
  end
  else
  begin
    LFraction := LMsec * FFadeRate;
    FFadeColor := FFadeFromColor * LFraction + FFadeToColor * (1.0 - LFraction);
  end;

  Result := FFadeColor.W <> 0.0;
  if Result then
    Inc(FCoveredViews);
end;

procedure TD3PlayerViewFade.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteVec4(FFadeColor);
  ASave.WriteVec4(FFadeToColor);
  ASave.WriteVec4(FFadeFromColor);
  ASave.WriteFloat(FFadeRate);
  ASave.WriteInt(FFadeTime);
  ASave.WriteInt(FFades);
  ASave.WriteInt(FFlashes);
  ASave.WriteInt(FCoveredViews);
end;

procedure TD3PlayerViewFade.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FFadeColor := ARestore.ReadVec4;
  FFadeToColor := ARestore.ReadVec4;
  FFadeFromColor := ARestore.ReadVec4;
  FFadeRate := ARestore.ReadFloat;
  FFadeTime := ARestore.ReadInt;
  FFades := ARestore.ReadInt;
  FFlashes := ARestore.ReadInt;
  FCoveredViews := ARestore.ReadInt;
end;

end.
