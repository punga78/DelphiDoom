{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the renderer rules of Strife                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.StrifeRules;

{$I Doom32.inc}

interface

uses
  DelphiDoom.TextureDefs.Intf,
  DelphiDoom.Engine.Renderer.CustomColormapRules;

type
  /// <summary>Strife: the teaser (missing patches, old TEXTURE1) and its status bar. No fuzz table</summary>
  TStrifeRendererRules = class(TRendererCustomColormapRules)
  public
    /// <summary>A warning only if the WAD is not the teaser; no patch instead</summary>
    procedure ReportMissingPatch(const APatchName: string; var APatchLump: Integer); override;
    /// <summary>ATeaser with the TEXTURE1 of the teaser</summary>
    function SelectTextureLoader(const ADefault, ATeaser: ITextureDefsLoader): ITextureDefsLoader; override;
    /// <summary>The view ends above the status bar (ST_HEIGHT), the blocks count from ST_Y</summary>
    procedure ViewHeights(out AFullViewHeight, ABlockBase, ABlockDivisor: Integer); override;
  end;

implementation

uses
  d_check,
  doomdef,
  i_system,
{$IFNDEF OPENGL}
  v_video,
{$ENDIF}
  v_data,
  st_stuff;

{ TStrifeRendererRules }

procedure TStrifeRendererRules.ReportMissingPatch(const APatchName: string; var APatchLump: Integer);
begin
  // JVAL: Display warning only if not teaser
  if TWadCheckRoutines.teaser = 0 then
    I_Warning('R_InitTextures(): Can not find patch "%s"'#13#10, [APatchName]);
end;

function TStrifeRendererRules.SelectTextureLoader(
  const ADefault, ATeaser: ITextureDefsLoader): ITextureDefsLoader;
begin
  if TWadCheckRoutines.D_UseOldTexture1 then
    Result := ATeaser
  else
    Result := ADefault;
end;

procedure TStrifeRendererRules.ViewHeights(out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
begin
{$IFDEF OPENGL}
  AFullViewHeight := trunc(ST_Y * TGameDefState.SCREENHEIGHT / 200);
  ABlockBase := trunc(ST_Y * TGameDefState.SCREENHEIGHT / 2000);
  ABlockDivisor := 1;
{$ELSE}
  AFullViewHeight := TGameDefState.SCREENHEIGHT - TVideoRoutines.V_PreserveY(ST_HEIGHT);
  ABlockBase := TVideoRoutines.V_PreserveY(ST_Y);
  ABlockDivisor := 10;
{$ENDIF}
end;

end.
