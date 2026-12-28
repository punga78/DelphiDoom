{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the FULLHD logo of the software renderer               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.PageLogo;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.PageLogo.Intf;

type
  /// <summary>
  ///   IEngineRendererPageLogo of the software renderer: the text of the branches without OPENGL
  ///   of D_PageDrawer of the four d_main.pas. It has the lump of the logo (fullhdpatch, before a
  ///   variable of each d_main)
  /// </summary>
  TEngineRendererPageLogo = class(TInterfacedObject, IEngineRendererPageLogo)
  strict private
    FShowLogo: PBoolean;
    FLogoLump: Integer;
  public
    /// <summary>
    ///   AShowLogo is the option showfullhdlogo of the .ini (written by address by m_defs, so it
    ///   is read at every page)
    /// </summary>
    constructor Create(const AShowLogo: PBoolean);
    /// <summary>The patch FULLHD at (120, 1020) on the first page, at 1920x1080 only</summary>
    procedure DrawOverPage(const ADemoSequence: Integer);
  end;

implementation

uses
  SysUtils,
  doomdef,
  r_defs,
  v_data,
  v_video,
  w_wad,
  z_zone;

const
  SNoShowLogo = 'TEngineRendererPageLogo: the option showfullhdlogo is nil';

{ TEngineRendererPageLogo }

constructor TEngineRendererPageLogo.Create(const AShowLogo: PBoolean);
begin
  inherited Create;
  if not Assigned(AShowLogo) then
    raise EArgumentNilException.Create(SNoShowLogo);
  FShowLogo := AShowLogo;
  FLogoLump := -2;
end;

procedure TEngineRendererPageLogo.DrawOverPage(const ADemoSequence: Integer);
var
  LPatch: Ppatch_t;
begin
  if FShowLogo^ then
    if ADemoSequence = 0 then
      if (TGameDefState.SCREENWIDTH = 1920) and (TGameDefState.SCREENHEIGHT = 1080) then
      begin
        if FLogoLump = -2 then
          FLogoLump := TWadRoutines.W_CheckNumForName('FULLHD');
        if FLogoLump > 0 then
        begin
          LPatch := TWadRoutines.W_CacheLumpNum(FLogoLump, PU_STATIC);
          TVideoRoutines.V_DrawPatch(120, 1020, SCN_FG, LPatch, false);
          TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
        end;
      end;
end;

end.
