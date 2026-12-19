{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - the contracts of the I3D models             }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.I3d.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Types,
  DelphiDoom.Models.I3d.Types,
  DelphiDoom.Models.Intf;

type
  /// <summary>
  ///   The data of an I3D model (OBJECT3D of Speed Haste): faces made of vertexes with their own
  ///   position, the materials, the textures of the file, and where the four tires of a car are.
  ///   The model keeps what the file says; how to draw it is up to II3dModelRenderer.
  /// </summary>
  II3dModel = interface
    /// <summary>
    /// The header as read from the file, with a scale of 0 replaced by I3D_DEFAULT_SCALE on each axis.
    /// </summary>
    ['{7B3E91C5-2A4D-4F68-B0E7-5D19C8A3F462}']
    function GetHeader: TI3dHeader;
    /// <summary>Number of faces actually read, which may differ from Header.FaceCount only if the file lies.</summary>
    function GetFaceCount: Integer;
    /// <summary>
    ///   All the faces (the array belongs to the model: do not change it). The renderer reads it
    ///   once for the whole model, not once for each face.
    /// </summary>
    function GetFaces: TArray<TI3dFace>;
    /// <summary>Number of materials of the model, with or without a texture.</summary>
    function GetMaterialCount: Integer;
    /// <summary>Material at a position; TextureIndex is -1 when the material has no texture.</summary>
    /// <param name="AIndex">Zero based material number.</param>
    /// <remarks>Raises EModelsException (SModelsI3dInvalidIndex) when out of range.</remarks>
    function GetMaterial(const AIndex: Integer): TI3dMaterial;
    /// <summary>Number of textures stored with the file, one for each material that has one.</summary>
    function GetTextureCount: Integer;
    /// <summary>Texture at a position: 64 or 256 pixels wide, 64 high, as palette indexes.</summary>
    /// <param name="AIndex">Zero based texture number (the TextureIndex of a material).</param>
    /// <remarks>Raises EModelsException (SModelsI3dInvalidIndex) when out of range.</remarks>
    function GetTexture(const AIndex: Integer): TI3dTexture;
    /// <summary>True when the header flags contain I3D_OBJECT_HAS_TIRES (the model is a car).</summary>
    function GetHasTires: Boolean;
    /// <summary>The box of one of the four tires (0..3), zero if the model has no tires or fewer than 64 faces</summary>
    function GetTire(const AIndex: Integer): TI3dTireBox;
    /// <summary>The texture of a material as $FFBBGGRR pixels (the bytes in memory are R, G, B, A), for a texture of the GPU</summary>
    function TextureToRgba(const AIndex: Integer): TArray<Cardinal>;
    /// <summary>The first material whose texture has this name (the case counts), or -1</summary>
    function FindMaterialByTextureName(const AName: string): Integer;
    /// <summary>
    ///   Applies the corrections of the file .txt next to the model, in order: a vertex that moves,
    ///   a face that is hidden or shown, the color of a face. A correction that points outside the
    ///   model is ignored. The tires are measured again.
    /// </summary>
    procedure ApplyCorrections(const ACorrections: TArray<TI3dCorrection>);
    /// <summary>File header; a scale that was 0 in the file is read as I3D_DEFAULT_SCALE.</summary>
    property Header: TI3dHeader read GetHeader;
    /// <summary>Number of faces in Faces, counting hidden ones.</summary>
    property FaceCount: Integer read GetFaceCount;
    /// <summary>Number of entries of Materials.</summary>
    property MaterialCount: Integer read GetMaterialCount;
    /// <summary>Material by position; EModelsException when the index is outside the list.</summary>
    property Materials[const AIndex: Integer]: TI3dMaterial read GetMaterial;
    /// <summary>Number of entries of Textures.</summary>
    property TextureCount: Integer read GetTextureCount;
    /// <summary>Texture by position; EModelsException when the index is outside the list.</summary>
    property Textures[const AIndex: Integer]: TI3dTexture read GetTexture;
    /// <summary>Whether the first 64 faces are the four tires; see Tires for the boxes.</summary>
    property HasTires: Boolean read GetHasTires;
    /// <summary>
    /// Box of tire 0 to 3 (0 and 1 are the front ones). All zero when the model has no tires or
    /// fewer than 64 faces; EModelsException for an index outside 0..3.
    /// </summary>
    property Tires[const AIndex: Integer]: TI3dTireBox read GetTire;
  end;

implementation

end.
