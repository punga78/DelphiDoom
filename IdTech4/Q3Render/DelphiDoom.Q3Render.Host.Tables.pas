{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the tables that R_Init makes               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Host.Tables;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Q3Render.Texture.Intf;

type
  /// <summary>The tables that R_Init makes: the system, the shader table of R1, the textures and the settings</summary>
  TQ3RenderTables = record
    /// <summary>Images, shaders, models, skins and the loader of worlds</summary>
    System: IQ3RenderSystem;
    /// <summary>tr.shaders of R1 (nil with R0)</summary>
    Table: IQ3ShaderTable;
    /// <summary>The textures of the context (nil without one)</summary>
    Textures: IQ3TextureStore;
    /// <summary>The settings of the renderer of R1</summary>
    Settings: TQ3RenderSettings;
    /// <summary>r_shadows read at every frame (TQ3RenderStartup.ShadowsOf); nil: Settings.Shadows stays</summary>
    ShadowsOf: TFunc<Integer>;
    /// <summary>The flare cvars read at every frame; nil: Settings.Flares stays</summary>
    FlaresOf: TFunc<TQ3FlareSettings>;
    /// <summary>The size of the picture (0: not said, 640 x 480 and the glconfig of the inner renderer)</summary>
    VidWidth: Integer;
    VidHeight: Integer;
    /// <summary>glConfig.isFullscreen and deviceSupportsGamma, with a size only</summary>
    Fullscreen: Boolean;
    DeviceSupportsGamma: Boolean;
  end;

  /// <summary>Makes the tables again (the composition root gives it, with the cvars it reads)</summary>
  TQ3RenderTablesMaker = reference to function: TQ3RenderTables;

implementation

end.
