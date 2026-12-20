{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the copies and of the dynamic     }
{  images                                                                      }
{                                                                              }
{  ID3DynamicImageSettings with the defaults of RenderSystem_init.cpp and of   }
{  the game (g_lowresFullscreenFX), changed by the console or by the tests.    }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.DynamicImageSettings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.DynamicImageSettings.Intf;

type
  /// <summary>
  ///   The cvars of the copies as fields, starting at the defaults of the original: r_skipCopyTexture,
  ///   r_skipDynamicTextures and g_lowresFullscreenFX all 0
  /// </summary>
  TD3DynamicImageSettings = class(TInterfacedObject, ID3DynamicImageSettings)
  strict private
    FSkipCopyTexture: Boolean;
    FSkipDynamicTextures: Boolean;
    FLowResFullscreenFx: Boolean;
  public
    /// <summary>r_skipCopyTexture</summary>
    function SkipCopyTexture: Boolean;
    /// <summary>r_skipDynamicTextures</summary>
    function SkipDynamicTextures: Boolean;
    /// <summary>g_lowresFullscreenFX</summary>
    function LowResFullscreenFx: Boolean;
    /// <summary>Sets r_skipCopyTexture</summary>
    procedure SetSkipCopyTexture(const AValue: Boolean);
    /// <summary>Sets r_skipDynamicTextures</summary>
    procedure SetSkipDynamicTextures(const AValue: Boolean);
    /// <summary>Sets g_lowresFullscreenFX</summary>
    procedure SetLowResFullscreenFx(const AValue: Boolean);
  end;

implementation

{ TD3DynamicImageSettings }

function TD3DynamicImageSettings.SkipCopyTexture: Boolean;
begin
  Result := FSkipCopyTexture;
end;

function TD3DynamicImageSettings.SkipDynamicTextures: Boolean;
begin
  Result := FSkipDynamicTextures;
end;

function TD3DynamicImageSettings.LowResFullscreenFx: Boolean;
begin
  Result := FLowResFullscreenFx;
end;

procedure TD3DynamicImageSettings.SetSkipCopyTexture(const AValue: Boolean);
begin
  FSkipCopyTexture := AValue;
end;

procedure TD3DynamicImageSettings.SetSkipDynamicTextures(const AValue: Boolean);
begin
  FSkipDynamicTextures := AValue;
end;

procedure TD3DynamicImageSettings.SetLowResFullscreenFx(const AValue: Boolean);
begin
  FLowResFullscreenFx := AValue;
end;

end.
