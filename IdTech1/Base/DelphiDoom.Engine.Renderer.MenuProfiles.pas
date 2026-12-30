{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the texts of the games in the items of the renderers   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.MenuProfiles;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.MenuPages.Types;

type
  /// <summary>
  ///   What the four m_menu.pas had different in the items that depend on the renderer: the composition root gives the
  ///   profile of its game to the pages of the renderer
  /// </summary>
  TRendererMenuProfiles = class sealed
  private
    class function Common: TRendererMenuProfile; static;
  public
    /// <summary>Doom (and Radix and Speed Haste, which use its menus): patches, and the item of the dither</summary>
    class function Doom: TRendererMenuProfile; static;
    /// <summary>Heretic</summary>
    class function Heretic: TRendererMenuProfile; static;
    /// <summary>Hexen: the item of the contrast of the perpendicular lines</summary>
    class function Hexen: TRendererMenuProfile; static;
    /// <summary>Strife: another name for precisescalefromglobalangle</summary>
    class function Strife: TRendererMenuProfile; static;
  end;

implementation

{ TRendererMenuProfiles }

class function TRendererMenuProfiles.Common: TRendererMenuProfile;
begin
  Result := Default(TRendererMenuProfile);
  Result.SoftwareItemName := '/Detail';
  Result.OpenGlItemName := '/OpenGL';
  Result.PreciseScaleName := '!Precise R_ScaleFromGlobalAngle';
end;

class function TRendererMenuProfiles.Doom: TRendererMenuProfile;
begin
  Result := Common;
  Result.SoftwareItemName := 'MENU_DET';
  Result.OpenGlItemName := 'MENU_OPE';
  Result.LightmapTitlePatch := 'MENU_LIG';
  Result.HasDither := True;
end;

class function TRendererMenuProfiles.Heretic: TRendererMenuProfile;
begin
  Result := Common;
end;

class function TRendererMenuProfiles.Hexen: TRendererMenuProfile;
begin
  Result := Common;
  Result.HasFakeContrast := True;
end;

class function TRendererMenuProfiles.Strife: TRendererMenuProfile;
begin
  Result := Common;
  Result.PreciseScaleName := '!Precise ScaleFromGlobalAngle';
end;

end.
