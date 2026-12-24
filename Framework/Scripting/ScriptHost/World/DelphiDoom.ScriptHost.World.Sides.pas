{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the side functions of PS_GAME                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  TSide and the Get/Set functions of the offsets and textures of a side, its  }
{  sector, validity and count (the PS_*Side* of psi_game.pas).                 }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.World.Sides;

interface

uses
  DelphiDoom.ScriptHost.Intf,
  DelphiDoom.ScriptHost.ScriptFunctionSection.Intf,
  DelphiDoom.ScriptHost.World.Intf;

type
  /// <summary>The side functions of the unit PS_GAME (called with the object as Self)</summary>
  TScriptSides = class(TInterfacedObject, IScriptSides, IScriptFunctionSection)
  strict private
    FWorld: IScriptWorld;
  public
    /// <summary>
    ///   Creates the side functions over the level of AWorld.
    /// </summary>
    /// <exception cref="EArgumentNilException">If the world is nil</exception>
    constructor Create(const AWorld: IScriptWorld);
    /// <summary>
    /// Registers the side functions in the script unit table.
    /// </summary>
    procedure Describe(const ATable: IScriptFunctionTable);
    /// <summary>
    /// Turns a side index into a script handle (index plus one), SCRIPT_INVALID_ID if the index is
    /// out of range.
    /// </summary>
    function TSide(const AId: Integer): Integer;
    /// <summary>
    /// Reads an offset from the world. The mid row offset is read from the bottom row, a defect of
    /// the old code that is kept. Gives 0 for an invalid side.
    /// </summary>
    function GetOffset(const ASide: Integer; const AKind: TScriptSideOffset): Integer;
    /// <summary>
    /// Writes an offset to the world, with the same mid row to bottom row substitution; ignored for
    /// an invalid side.
    /// </summary>
    procedure SetOffset(const ASide: Integer; const AKind: TScriptSideOffset; const AValue: Integer);
    /// <summary>
    /// Reads a texture name from the world; empty for an invalid side.
    /// </summary>
    function GetTexture(const ASide: Integer; const APart: TScriptSidePart): string;
    /// <summary>
    /// Writes a texture name to the world; ignored for an invalid side.
    /// </summary>
    procedure SetTexture(const ASide: Integer; const APart: TScriptSidePart; const AName: string);
    /// <summary>
    /// Gives the sector index of a side, SCRIPT_INVALID_ID for an invalid side.
    /// </summary>
    function GetSideSector(const ASide: Integer): Integer;
    /// <summary>
    /// Checks the index against the side count of the world.
    /// </summary>
    function IsValidSide(const ASide: Integer): Boolean;
    /// <summary>
    /// Gives the side count of the world.
    /// </summary>
    function GetSideCount: Integer;
    // the methods below are the ones that scripts call: the names of the scripts are in Describe
    /// <summary>
    /// Script property: the texture offset of the side.
    /// </summary>
    function GetSideTextureOffset(const ASide: Integer): Integer;
    /// <summary>
    /// Script property: sets the texture offset of the side.
    /// </summary>
    procedure SetSideTextureOffset(const ASide: Integer; const AValue: Integer);
    /// <summary>
    /// Script property: the offset of the top texture of the side.
    /// </summary>
    function GetSideTopTextureOffset(const ASide: Integer): Integer;
    /// <summary>
    /// Script property: sets the offset of the top texture of the side.
    /// </summary>
    procedure SetSideTopTextureOffset(const ASide: Integer; const AValue: Integer);
    /// <summary>
    /// Script property: the offset of the bottom texture of the side.
    /// </summary>
    function GetSideBottomTextureOffset(const ASide: Integer): Integer;
    /// <summary>
    /// Script property: sets the offset of the bottom texture of the side.
    /// </summary>
    procedure SetSideBottomTextureOffset(const ASide: Integer; const AValue: Integer);
    /// <summary>
    /// Script property: the offset of the middle texture of the side.
    /// </summary>
    function GetSideMidTextureOffset(const ASide: Integer): Integer;
    /// <summary>
    /// Script property: sets the offset of the middle texture of the side.
    /// </summary>
    procedure SetSideMidTextureOffset(const ASide: Integer; const AValue: Integer);
    /// <summary>
    /// Script property: the row offset of the side.
    /// </summary>
    function GetSideRowOffset(const ASide: Integer): Integer;
    /// <summary>
    /// Script property: sets the row offset of the side.
    /// </summary>
    procedure SetSideRowOffset(const ASide: Integer; const AValue: Integer);
    /// <summary>
    /// Script property: the row offset of the top part of the side.
    /// </summary>
    function GetSideTopRowOffset(const ASide: Integer): Integer;
    /// <summary>
    /// Script property: sets the row offset of the top part of the side.
    /// </summary>
    procedure SetSideTopRowOffset(const ASide: Integer; const AValue: Integer);
    /// <summary>
    /// Script property: the row offset of the bottom part of the side.
    /// </summary>
    function GetSideBottomRowOffset(const ASide: Integer): Integer;
    /// <summary>
    /// Script property: sets the row offset of the bottom part of the side.
    /// </summary>
    procedure SetSideBottomRowOffset(const ASide: Integer; const AValue: Integer);
    /// <summary>
    /// Script property: the mid row offset, which in fact reads the bottom row offset (kept defect).
    /// </summary>
    function GetSideMidRowOffset(const ASide: Integer): Integer;
    /// <summary>
    /// Script property: sets the mid row offset, which in fact writes the bottom row offset (kept
    /// defect).
    /// </summary>
    procedure SetSideMidRowOffset(const ASide: Integer; const AValue: Integer);
    /// <summary>
    /// Script property: the name of the top texture of the side.
    /// </summary>
    function GetSideTopTexture(const ASide: Integer): string;
    /// <summary>
    /// Script property: sets the top texture of the side by name.
    /// </summary>
    procedure SetSideTopTexture(const ASide: Integer; const AName: string);
    /// <summary>
    /// Script property: the name of the bottom texture of the side.
    /// </summary>
    function GetSideBottomTexture(const ASide: Integer): string;
    /// <summary>
    /// Script property: sets the bottom texture of the side by name.
    /// </summary>
    procedure SetSideBottomTexture(const ASide: Integer; const AName: string);
    /// <summary>
    /// Script property: the name of the middle texture of the side.
    /// </summary>
    function GetSideMiddleTexture(const ASide: Integer): string;
    /// <summary>
    /// Script property: sets the middle texture of the side by name.
    /// </summary>
    procedure SetSideMiddleTexture(const ASide: Integer; const AName: string);
  end;

implementation

uses
  System.SysUtils;

{ TScriptSides }

constructor TScriptSides.Create(const AWorld: IScriptWorld);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  FWorld := AWorld;
end;

procedure TScriptSides.Describe(const ATable: IScriptFunctionTable);
begin
  ATable.AddMethodWithCustomResult('procedure TSide(const id: Integer);', '!TSide',
    'function TSide(const id: Integer): !TSide;', Self, @TScriptSides.TSide);
  ATable.AddMethod('function GetSideTextureOffset(const sd: Integer): fixed_t;', Self,
    @TScriptSides.GetSideTextureOffset);
  ATable.AddMethod('procedure SetSideTextureOffset(const sd: Integer; const offs: fixed_t);', Self,
    @TScriptSides.SetSideTextureOffset);
  ATable.AddMethod('function GetSideTopTextureOffset(const sd: Integer): Integer;', Self,
    @TScriptSides.GetSideTopTextureOffset);
  ATable.AddMethod('procedure SetSideTopTextureOffset(const sd: Integer; const offs: Integer);', Self,
    @TScriptSides.SetSideTopTextureOffset);
  ATable.AddMethod('function GetSideBottomTextureOffset(const sd: Integer): Integer;', Self,
    @TScriptSides.GetSideBottomTextureOffset);
  ATable.AddMethod('procedure SetSideBottomTextureOffset(const sd: Integer; const offs: Integer);', Self,
    @TScriptSides.SetSideBottomTextureOffset);
  ATable.AddMethod('function GetSideMidTextureOffset(const sd: Integer): Integer;', Self,
    @TScriptSides.GetSideMidTextureOffset);
  ATable.AddMethod('procedure SetSideMidTextureOffset(const sd: Integer; const offs: Integer);', Self,
    @TScriptSides.SetSideMidTextureOffset);
  ATable.AddMethod('function GetSideRowOffset(const sd: Integer): fixed_t;', Self,
    @TScriptSides.GetSideRowOffset);
  ATable.AddMethod('procedure SetSideRowOffset(const sd: Integer; const offs: fixed_t);', Self,
    @TScriptSides.SetSideRowOffset);
  ATable.AddMethod('function GetSideTopRowOffset(const sd: Integer): Integer;', Self,
    @TScriptSides.GetSideTopRowOffset);
  ATable.AddMethod('procedure SetSideTopRowOffset(const sd: Integer; const offs: Integer);', Self,
    @TScriptSides.SetSideTopRowOffset);
  ATable.AddMethod('function GetSideBottomRowOffset(const sd: Integer): Integer;', Self,
    @TScriptSides.GetSideBottomRowOffset);
  ATable.AddMethod('procedure SetSideBottomRowOffset(const sd: Integer; const offs: Integer);', Self,
    @TScriptSides.SetSideBottomRowOffset);
  ATable.AddMethod('function GetSideMidRowOffset(const sd: Integer): Integer;', Self,
    @TScriptSides.GetSideMidRowOffset);
  ATable.AddMethod('procedure SetSideMidRowOffset(const sd: Integer; const offs: Integer);', Self,
    @TScriptSides.SetSideMidRowOffset);
  ATable.AddMethod('function GetSideTopTexture(const sd: Integer): string;', Self,
    @TScriptSides.GetSideTopTexture);
  ATable.AddMethod('procedure SetSideTopTexture(const sd: Integer; const tex: string);', Self,
    @TScriptSides.SetSideTopTexture);
  ATable.AddMethod('function GetSideBottomTexture(const sd: Integer): string;', Self,
    @TScriptSides.GetSideBottomTexture);
  ATable.AddMethod('procedure SetSideBottomTexture(const sd: Integer; const tex: string);', Self,
    @TScriptSides.SetSideBottomTexture);
  ATable.AddMethod('function GetSideMiddleTexture(const sd: Integer): string;', Self,
    @TScriptSides.GetSideMiddleTexture);
  ATable.AddMethod('procedure SetSideMiddleTexture(const sd: Integer; const tex: string);', Self,
    @TScriptSides.SetSideMiddleTexture);
  ATable.AddMethod('function GetSideSector(const sd: Integer): integer;', Self,
    @TScriptSides.GetSideSector);
  ATable.AddMethod('function IsValidSide(const sd: Integer): boolean;', Self,
    @TScriptSides.IsValidSide);
  ATable.AddMethod('function GetSideCount: Integer;', Self, @TScriptSides.GetSideCount);
end;

function TScriptSides.TSide(const AId: Integer): Integer;
begin
  if IsValidSide(AId) then
    Result := AId + 1
  else
    Result := SCRIPT_INVALID_ID;
end;

function TScriptSides.GetOffset(const ASide: Integer; const AKind: TScriptSideOffset): Integer;
var
  LKind: TScriptSideOffset;
begin
  LKind := AKind;
  // defect of the old code, kept: the "mid row offset" of a side is its bottom row offset
  if LKind = sofMidRow then
    LKind := sofBottomRow;
  if IsValidSide(ASide) then
    Result := FWorld.SideOffset(ASide, LKind)
  else
    Result := 0;
end;

procedure TScriptSides.SetOffset(const ASide: Integer; const AKind: TScriptSideOffset;
  const AValue: Integer);
var
  LKind: TScriptSideOffset;
begin
  LKind := AKind;
  // the same defect, on the write
  if LKind = sofMidRow then
    LKind := sofBottomRow;
  if IsValidSide(ASide) then
    FWorld.SetSideOffset(ASide, LKind, AValue);
end;

function TScriptSides.GetTexture(const ASide: Integer; const APart: TScriptSidePart): string;
begin
  if IsValidSide(ASide) then
    Result := FWorld.SideTexture(ASide, APart)
  else
    Result := '';
end;

procedure TScriptSides.SetTexture(const ASide: Integer; const APart: TScriptSidePart;
  const AName: string);
begin
  if IsValidSide(ASide) then
    FWorld.SetSideTexture(ASide, APart, AName);
end;

function TScriptSides.GetSideSector(const ASide: Integer): Integer;
begin
  if IsValidSide(ASide) then
    Result := FWorld.SideSectorId(ASide)
  else
    Result := SCRIPT_INVALID_ID;
end;

function TScriptSides.IsValidSide(const ASide: Integer): Boolean;
begin
  Result := (ASide >= 0) and (ASide < FWorld.SideCount);
end;

function TScriptSides.GetSideCount: Integer;
begin
  Result := FWorld.SideCount;
end;

function TScriptSides.GetSideTextureOffset(const ASide: Integer): Integer;
begin
  Result := GetOffset(ASide, sofTexture);
end;

procedure TScriptSides.SetSideTextureOffset(const ASide: Integer; const AValue: Integer);
begin
  SetOffset(ASide, sofTexture, AValue);
end;

function TScriptSides.GetSideTopTextureOffset(const ASide: Integer): Integer;
begin
  Result := GetOffset(ASide, sofTopTexture);
end;

procedure TScriptSides.SetSideTopTextureOffset(const ASide: Integer; const AValue: Integer);
begin
  SetOffset(ASide, sofTopTexture, AValue);
end;

function TScriptSides.GetSideBottomTextureOffset(const ASide: Integer): Integer;
begin
  Result := GetOffset(ASide, sofBottomTexture);
end;

procedure TScriptSides.SetSideBottomTextureOffset(const ASide: Integer; const AValue: Integer);
begin
  SetOffset(ASide, sofBottomTexture, AValue);
end;

function TScriptSides.GetSideMidTextureOffset(const ASide: Integer): Integer;
begin
  Result := GetOffset(ASide, sofMiddleTexture);
end;

procedure TScriptSides.SetSideMidTextureOffset(const ASide: Integer; const AValue: Integer);
begin
  SetOffset(ASide, sofMiddleTexture, AValue);
end;

function TScriptSides.GetSideRowOffset(const ASide: Integer): Integer;
begin
  Result := GetOffset(ASide, sofRow);
end;

procedure TScriptSides.SetSideRowOffset(const ASide: Integer; const AValue: Integer);
begin
  SetOffset(ASide, sofRow, AValue);
end;

function TScriptSides.GetSideTopRowOffset(const ASide: Integer): Integer;
begin
  Result := GetOffset(ASide, sofTopRow);
end;

procedure TScriptSides.SetSideTopRowOffset(const ASide: Integer; const AValue: Integer);
begin
  SetOffset(ASide, sofTopRow, AValue);
end;

function TScriptSides.GetSideBottomRowOffset(const ASide: Integer): Integer;
begin
  Result := GetOffset(ASide, sofBottomRow);
end;

procedure TScriptSides.SetSideBottomRowOffset(const ASide: Integer; const AValue: Integer);
begin
  SetOffset(ASide, sofBottomRow, AValue);
end;

function TScriptSides.GetSideMidRowOffset(const ASide: Integer): Integer;
begin
  Result := GetOffset(ASide, sofMidRow);
end;

procedure TScriptSides.SetSideMidRowOffset(const ASide: Integer; const AValue: Integer);
begin
  SetOffset(ASide, sofMidRow, AValue);
end;

function TScriptSides.GetSideTopTexture(const ASide: Integer): string;
begin
  Result := GetTexture(ASide, sspTop);
end;

procedure TScriptSides.SetSideTopTexture(const ASide: Integer; const AName: string);
begin
  SetTexture(ASide, sspTop, AName);
end;

function TScriptSides.GetSideBottomTexture(const ASide: Integer): string;
begin
  Result := GetTexture(ASide, sspBottom);
end;

procedure TScriptSides.SetSideBottomTexture(const ASide: Integer; const AName: string);
begin
  SetTexture(ASide, sspBottom, AName);
end;

function TScriptSides.GetSideMiddleTexture(const ASide: Integer): string;
begin
  Result := GetTexture(ASide, sspMiddle);
end;

procedure TScriptSides.SetSideMiddleTexture(const ASide: Integer; const AName: string);
begin
  SetTexture(ASide, sspMiddle, AName);
end;

end.
