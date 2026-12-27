{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MDR skeletal models of ioquake3: the model  }
{  Based on ioquake3 (qcommon\qfiles.h), itself based on the Quake III Arena   }
{  GPL Source Code. Copyright (C) 1999-2005 Id Software, Inc. and the ioquake3 }
{  contributors. This unit is derived from that source code and is therefore  }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Mdr.Model;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Mdr.Types, DelphiDoom.Models.Mdr.Intf;

type
  /// <summary>The data of an MDR file as IMdrModel</summary>
  TMdrModel = class(TInterfacedObject, IMdrModel)
  strict private
    FName: AnsiString;
    FNumBones: Integer;
    FNumLods: Integer;
    FFrames: TArray<TMdrFrame>;
    FLods: TArray<TMdrLod>;
    FTags: TArray<TMdrTag>;
  public
    /// <summary>Keeps the arrays it is given; ANumLods is the count of the file (ALods has max(0, ANumLods))</summary>
    constructor Create(const AName: AnsiString; ANumBones, ANumLods: Integer; const AFrames: TArray<TMdrFrame>;
      const ALods: TArray<TMdrLod>; const ATags: TArray<TMdrTag>);
    /// <inheritdoc/>
    function GetName: AnsiString;
    /// <inheritdoc/>
    function GetNumFrames: Integer;
    /// <inheritdoc/>
    function GetNumBones: Integer;
    /// <inheritdoc/>
    function GetNumLods: Integer;
    /// <inheritdoc/>
    function GetNumTags: Integer;
    /// <inheritdoc/>
    function GetFrame(AIndex: Integer): TMdrFrame;
    /// <inheritdoc/>
    function GetLod(AIndex: Integer): TMdrLod;
    /// <inheritdoc/>
    function GetTag(AIndex: Integer): TMdrTag;
  end;

implementation

constructor TMdrModel.Create(const AName: AnsiString; ANumBones, ANumLods: Integer;
  const AFrames: TArray<TMdrFrame>; const ALods: TArray<TMdrLod>; const ATags: TArray<TMdrTag>);
begin
  inherited Create;
  FName := AName;
  FNumBones := ANumBones;
  FNumLods := ANumLods;
  FFrames := AFrames;
  FLods := ALods;
  FTags := ATags;
end;

function TMdrModel.GetName: AnsiString;
begin
  Result := FName;
end;

function TMdrModel.GetNumFrames: Integer;
begin
  Result := Length(FFrames);
end;

function TMdrModel.GetNumBones: Integer;
begin
  Result := FNumBones;
end;

function TMdrModel.GetNumLods: Integer;
begin
  Result := FNumLods;
end;

function TMdrModel.GetNumTags: Integer;
begin
  Result := Length(FTags);
end;

function TMdrModel.GetFrame(AIndex: Integer): TMdrFrame;
begin
  if (AIndex < 0) or (AIndex > High(FFrames)) then
    raise EArgumentOutOfRangeException.Create('AIndex');
  Result := FFrames[AIndex];
end;

function TMdrModel.GetLod(AIndex: Integer): TMdrLod;
begin
  if (AIndex < 0) or (AIndex > High(FLods)) then
    raise EArgumentOutOfRangeException.Create('AIndex');
  Result := FLods[AIndex];
end;

function TMdrModel.GetTag(AIndex: Integer): TMdrTag;
begin
  if (AIndex < 0) or (AIndex > High(FTags)) then
    raise EArgumentOutOfRangeException.Create('AIndex');
  Result := FTags[AIndex];
end;

end.
