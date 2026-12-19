{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the textures that the functions of scripts describe    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Script.Textures;

interface

uses
  DelphiDoom.ScriptHost.Game.Intf;

type
  /// <summary>
  ///   The textures of the level for the scripts (r_data). The only class of the texture
  ///   functions that reads them; the number of a texture by name is the one that the other
  ///   functions of psi_game use
  /// </summary>
  TEngineScriptTextures = class(TInterfacedObject, IScriptTextureSource)
  public
    /// <summary>
    ///   Returns the texture number for AName using the same lookup (_textureidfromname of psi_game) as the other
    ///   game functions of the scripts.
    /// </summary>
    function TextureId(const AName: string): Integer;
    /// <summary>
    ///   Returns the number of wall textures loaded (numtextures of r_data).
    /// </summary>
    function TextureCount: Integer;
    /// <summary>
    ///   Returns the width in pixels of the texture AId in the textures array of r_data; AId must be valid.
    /// </summary>
    function TextureWidth(const AId: Integer): Integer;
    /// <summary>
    ///   Returns the height in pixels of the texture AId in the textures array of r_data; AId must be valid.
    /// </summary>
    function TextureHeight(const AId: Integer): Integer;
  end;

implementation

uses
  psi_game,
  r_data;

{ TEngineScriptTextures }

function TEngineScriptTextures.TextureId(const AName: string): Integer;
begin
  Result := TScriptGameImports._textureidfromname(AName);
end;

function TEngineScriptTextures.TextureCount: Integer;
begin
  Result := TRendererData.numtextures;
end;

function TEngineScriptTextures.TextureWidth(const AId: Integer): Integer;
begin
  Result := TRendererData.textures[AId].width;
end;

function TEngineScriptTextures.TextureHeight(const AId: Integer): Integer;
begin
  Result := TRendererData.textures[AId].height;
end;

end.
