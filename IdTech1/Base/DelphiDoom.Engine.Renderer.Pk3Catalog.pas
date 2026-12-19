{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the images of a PK3 for the renderer library           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Pk3Catalog;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Renderer.Intf, DelphiDoom.Engine.Texture.Intf;

type
  /// <summary>
  ///   What the selector of the images of a PK3 asks: the extensions that the decoders read
  ///   (IEngineTextureFiles), the lumps of the WAD (W_CheckNumForName) and the textures that are
  ///   already there (R_CheckTextureNumForName)
  /// </summary>
  TEngineRendererPk3Catalog = class(TInterfacedObject, IRendererPk3Catalog)
  strict private
    FFiles: IEngineTextureFiles;
  public
    /// <summary>
    ///   Receives the texture files service that knows the image extensions the decoders read. Raises
    ///   EArgumentNilException when AFiles is nil.
    /// </summary>
    constructor Create(const AFiles: IEngineTextureFiles);
    /// <summary>
    ///   Tells whether AExtension is one of the image extensions that the engine decoders can read, asking the
    ///   texture files service.
    /// </summary>
    function IsTextureExtension(const AExtension: string): Boolean;
    /// <summary>
    ///   Returns True when the WAD directory has a lump called AName (W_CheckNumForName).
    /// </summary>
    function HasLump(const AName: string): Boolean;
    /// <summary>
    ///   Returns the number of the already loaded texture called AName, or a negative value when there is none
    ///   (R_CheckTextureNumForName).
    /// </summary>
    function TextureNumber(const AName: string): Integer;
  end;

implementation

uses
  System.SysUtils,
  r_data,
  w_wad;

{ TEngineRendererPk3Catalog }

constructor TEngineRendererPk3Catalog.Create(const AFiles: IEngineTextureFiles);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  FFiles := AFiles;
end;

function TEngineRendererPk3Catalog.IsTextureExtension(const AExtension: string): Boolean;
begin
  Result := FFiles.IsTextureExtension(AExtension);
end;

function TEngineRendererPk3Catalog.HasLump(const AName: string): Boolean;
begin
  Result := TWadRoutines.W_CheckNumForName(AName) >= 0;
end;

function TEngineRendererPk3Catalog.TextureNumber(const AName: string): Integer;
begin
  Result := TRendererData.R_CheckTextureNumForName(AName);
end;

end.
