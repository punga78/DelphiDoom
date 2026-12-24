{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MD4 skeletal models: the model              }
{  Based on the Quake III Arena GPL Source Code (id Software).                 }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Md4.Model;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Md4.Types, DelphiDoom.Models.Md4.Intf;

type
  /// <summary>The data of an MD4 file as IMd4Model</summary>
  TMd4Model = class(TInterfacedObject, IMd4Model)
  strict private
    FName: string;
    FNumBones: Integer;
    FFrames: TArray<TMd4Frame>;
    FLods: TArray<TMd4Lod>;
  public
    /// <summary>Keeps the arrays it is given</summary>
    constructor Create(const AName: string; ANumBones: Integer; const AFrames: TArray<TMd4Frame>;
      const ALods: TArray<TMd4Lod>);
    /// <inheritdoc/>
    function GetName: string;
    /// <inheritdoc/>
    function GetNumFrames: Integer;
    /// <inheritdoc/>
    function GetNumBones: Integer;
    /// <inheritdoc/>
    function GetNumLods: Integer;
    /// <inheritdoc/>
    function GetFrame(AIndex: Integer): TMd4Frame;
    /// <inheritdoc/>
    function GetLod(AIndex: Integer): TMd4Lod;
  end;

implementation

constructor TMd4Model.Create(const AName: string; ANumBones: Integer; const AFrames: TArray<TMd4Frame>;
  const ALods: TArray<TMd4Lod>);
begin
  inherited Create;
  FName := AName;
  FNumBones := ANumBones;
  FFrames := AFrames;
  FLods := ALods;
end;

function TMd4Model.GetName: string;
begin
  Result := FName;
end;

function TMd4Model.GetNumFrames: Integer;
begin
  Result := Length(FFrames);
end;

function TMd4Model.GetNumBones: Integer;
begin
  Result := FNumBones;
end;

function TMd4Model.GetNumLods: Integer;
begin
  Result := Length(FLods);
end;

function TMd4Model.GetFrame(AIndex: Integer): TMd4Frame;
begin
  if (AIndex < 0) or (AIndex > High(FFrames)) then
    raise EArgumentOutOfRangeException.Create('AIndex');
  Result := FFrames[AIndex];
end;

function TMd4Model.GetLod(AIndex: Integer): TMd4Lod;
begin
  if (AIndex < 0) or (AIndex > High(FLods)) then
    raise EArgumentOutOfRangeException.Create('AIndex');
  Result := FLods[AIndex];
end;

end.
