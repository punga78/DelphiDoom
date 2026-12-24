{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity with the real C++ of  }
{  idSaveGame and idRestoreGame (Tools\Verifica\255\harness_savegame.cpp)      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SaveGameParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   The scenarios of Tests\Data\D3Game\savegame\scenarios run on TD3SaveGame, TD3RestoreGame and TD3SaveClassTable
  ///   and must write the golden files that the real C++ wrote (Tools\Verifica\255\Build-Harness-SaveGame.ps1): the
  ///   bytes of the save and every value read back, bit for bit
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSaveGameParity = class
  public
    [Test]
    [TestCase('TipiDiBaseStringheENumeroDiBuild', 'basic')]
    [TestCase('DizionariOrdineEMenoUno', 'dict')]
    [TestCase('ListaDegliOggettiEClassi', 'objects')]
    [TestCase('ErroriDelRestore', 'errors')]
    [TestCase('UsercmdTraceETraceModel', 'structs')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec2,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.MathCore.Float.Vec5,
  DelphiDoom.MathCore.Float.Vec6, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.TraceModel,
  DelphiDoom.Collision.Types, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.SaveGame,
  DelphiDoom.D3Game.RestoreGame, DelphiDoom.Tests.D3Game.SaveClasses, DelphiDoom.Tests.Shared.Files;

type
  /// <summary>The commands of harness_savegame.cpp on the Delphi classes</summary>
  TD3SaveGameScenarioRunner = class
  strict private
    FLines: TStringList;
    FRig: TTestSaveClassRig;
    FWords: TArray<string>;
    FRest: string;
    FWriteStream: TMemoryStream;
    FReadStream: TMemoryStream;
    FSave: ID3SaveGame;
    FRestore: ID3RestoreGame;
    FDict: TIdDict;
    FObjectIds: TStringList;
    FObjects: TList<TD3Class>;
    FMaterials: TObjectList<TCollisionMaterial>;
    class function Bits(const AValue: Single): string; static;
    class function GeoVec(const AValue: TGeoVec3): string; static;
    class function IdVec(const AValue: TIdVec3): string; static;
    function Num(const AIndex: Integer): Single;
    function Int(const AIndex: Integer): Integer;
    function Word(const AIndex: Integer): string;
    function Vec(const AIndex: Integer): TIdVec3;
    function Geo(const AIndex: Integer): TGeoVec3;
    function Obj(const AId: string): TD3Class;
    function Material(const AName: string): TCollisionMaterial;
    function FindMaterial(const AName: AnsiString): TCollisionMaterial;
    function RestoredIndex(const AObject: TObject): Integer;
    function Reference(const AObject: TObject): string;
    procedure PrintState(const AWho: string; const AIndex: Integer; const AObject: TD3Class);
    procedure PrintTrace(const ATrace: TCollisionTrace);
    procedure PrintTraceModel(const AModel: TTraceModel);
    procedure PrintDict;
    function RunWrite(const ACommand: string): Boolean;
    function RunObjects(const ACommand: string): Boolean;
    function RunRead(const ACommand: string): Boolean;
    procedure RunCommand(const ACommand: string);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Run(const AScenario: TStrings);
    property Lines: TStringList read FLines;
  end;

const
  // the materials of Tools\Verifica\108\stubs.cpp: any other name gives textures/solid
  CKnownMaterials: array[0..8] of string = ('_tracemodel', 'textures/solid', 'textures/clip', 'textures/water',
    'textures/glass', 'textures/backsides', 'textures/body', 'textures/areaportal', 'textures/nonsolid');

constructor TD3SaveGameScenarioRunner.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
  FRig := TTestSaveClassRig.Create(FLines);
  FWriteStream := TMemoryStream.Create;
  FReadStream := TMemoryStream.Create;
  FDict := TIdDict.Create;
  FObjectIds := TStringList.Create;
  FObjects := TList<TD3Class>.Create;
  FMaterials := TObjectList<TCollisionMaterial>.Create(True);
end;

destructor TD3SaveGameScenarioRunner.Destroy;
var
  LObject: TD3Class;
begin
  if Assigned(FRestore) then
    FRestore.DeleteObjects;
  FRestore := nil;
  FSave := nil;
  for LObject in FObjects do
    LObject.Free;
  FObjects.Free;
  FObjectIds.Free;
  FDict.Free;
  FReadStream.Free;
  FWriteStream.Free;
  FMaterials.Free;
  FRig.Free;
  FLines.Free;
  inherited Destroy;
end;

class function TD3SaveGameScenarioRunner.Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

class function TD3SaveGameScenarioRunner.GeoVec(const AValue: TGeoVec3): string;
begin
  Result := Bits(AValue.X) + Bits(AValue.Y) + Bits(AValue.Z);
end;

class function TD3SaveGameScenarioRunner.IdVec(const AValue: TIdVec3): string;
begin
  Result := Bits(AValue.X) + Bits(AValue.Y) + Bits(AValue.Z);
end;

function TD3SaveGameScenarioRunner.Word(const AIndex: Integer): string;
begin
  if AIndex < Length(FWords) then
    Result := FWords[AIndex]
  else
    Result := '';
end;

function TD3SaveGameScenarioRunner.Num(const AIndex: Integer): Single;
var
  LBits: Cardinal;
  LDouble: Double;
begin
  if Word(AIndex).StartsWith('x') then
  begin
    LBits := Cardinal(StrToInt64('$' + Word(AIndex).Substring(1)));
    Exit(PSingle(@LBits)^);
  end;
  // atof gives a double, the harness makes it a float
  LDouble := StrToFloat(Word(AIndex), TFormatSettings.Invariant);
  Result := LDouble;
end;

function TD3SaveGameScenarioRunner.Int(const AIndex: Integer): Integer;
begin
  Result := StrToInt(Word(AIndex));
end;

function TD3SaveGameScenarioRunner.Vec(const AIndex: Integer): TIdVec3;
begin
  Result.X := Num(AIndex);
  Result.Y := Num(AIndex + 1);
  Result.Z := Num(AIndex + 2);
end;

function TD3SaveGameScenarioRunner.Geo(const AIndex: Integer): TGeoVec3;
begin
  Result := TGeoVec3.Make(Num(AIndex), Num(AIndex + 1), Num(AIndex + 2));
end;

function TD3SaveGameScenarioRunner.Obj(const AId: string): TD3Class;
var
  LIndex: Integer;
begin
  if AId = '-' then
    Exit(nil);
  LIndex := FObjectIds.IndexOf(AId);
  if LIndex < 0 then
  begin
    FLines.Add('UNKNOWN object ' + AId);
    Exit(nil);
  end;
  Result := FObjects[LIndex];
end;

function TD3SaveGameScenarioRunner.Material(const AName: string): TCollisionMaterial;
begin
  if (AName = '') or (AName = '-') then
    Exit(nil);
  Result := TCollisionMaterial.Create(AName, 0, False, False, 0);
  FMaterials.Add(Result);
end;

function TD3SaveGameScenarioRunner.FindMaterial(const AName: AnsiString): TCollisionMaterial;
var
  LName: string;
  LKnown: string;
begin
  LName := 'textures/solid';
  for LKnown in CKnownMaterials do
    if SameText(LKnown, string(AName)) then
      LName := LKnown;
  Result := Material(LName);
end;

function TD3SaveGameScenarioRunner.RestoredIndex(const AObject: TObject): Integer;
var
  LIndex: Integer;
begin
  Result := -1;
  if not Assigned(FRestore) then
    Exit;
  for LIndex := 1 to FRestore.ObjectCount - 1 do
    if FRestore.ObjectAt(LIndex) = AObject then
      Exit(LIndex);
end;

function TD3SaveGameScenarioRunner.Reference(const AObject: TObject): string;
var
  LIndex: Integer;
begin
  if not Assigned(AObject) then
    Exit('NULL');
  LIndex := RestoredIndex(AObject);
  if LIndex > 0 then
    Exit(Format('restored %d', [LIndex]));
  LIndex := FObjects.IndexOf(TD3Class(AObject));
  if LIndex >= 0 then
    Result := 'scenario ' + FObjectIds[LIndex]
  else
    Result := 'scenario ?';
end;

procedure TD3SaveGameScenarioRunner.PrintState(const AWho: string; const AIndex: Integer; const AObject: TD3Class);
var
  LLine: string;
begin
  LLine := Format('STATE %s %d %s', [AWho, AIndex, string(AObject.GetClassname)]);
  if AObject is TTestSaveA then
    LLine := LLine + Format(' a %d link %s', [TTestSaveA(AObject).A, Reference(TTestSaveA(AObject).Link)]);
  if AObject is TTestSaveC then
    LLine := LLine + ' c' + Bits(TTestSaveC(AObject).C) + Format(' name ''%s''', [string(TTestSaveC(AObject).Name)]);
  if AObject is TTestSaveEntity then
    LLine := LLine + Format(' a %d', [TTestSaveEntity(AObject).A]);
  FLines.Add(LLine);
end;

procedure TD3SaveGameScenarioRunner.PrintTrace(const ATrace: TCollisionTrace);
var
  LLine: string;
  LRow: Integer;
  LMaterial: string;
begin
  LLine := 'TRACE' + Bits(ATrace.Fraction) + GeoVec(ATrace.EndPos);
  for LRow := 0 to 2 do
    LLine := LLine + GeoVec(ATrace.EndAxis.Rows[LRow]);
  LLine := LLine + Format(' %d', [Ord(ATrace.C.ContactType)]) + GeoVec(ATrace.C.Point) + GeoVec(ATrace.C.Normal) +
    Bits(ATrace.C.Dist);
  if Assigned(ATrace.C.Material) then
    LMaterial := ATrace.C.Material.Name
  else
    LMaterial := 'NULL';
  FLines.Add(LLine + Format(' %d %s %d %d %d %d', [ATrace.C.Contents, LMaterial, ATrace.C.ModelFeature,
    ATrace.C.TrmFeature, ATrace.C.EntityNum, ATrace.C.Id]));
end;

procedure TD3SaveGameScenarioRunner.PrintTraceModel(const AModel: TTraceModel);
var
  LIndex: Integer;
  LEdge: Integer;
  LLine: string;
begin
  FLines.Add(Format('TRACEMODEL %d %d %d %d', [Ord(AModel.Kind), AModel.NumVerts, AModel.NumEdges, AModel.NumPolys]) +
    GeoVec(AModel.Offset) + GeoVec(AModel.Bounds.Mins) + GeoVec(AModel.Bounds.Maxs) +
    Format(' %d', [Ord(AModel.IsConvex)]));
  for LIndex := 0 to MAX_TRACEMODEL_VERTS - 1 do
    FLines.Add(Format('TMVERT %d', [LIndex]) + GeoVec(AModel.Verts[LIndex]));
  for LIndex := 0 to MAX_TRACEMODEL_EDGES do
    FLines.Add(Format('TMEDGE %d %d %d', [LIndex, AModel.Edges[LIndex].V[0], AModel.Edges[LIndex].V[1]]) +
      GeoVec(AModel.Edges[LIndex].Normal));
  for LIndex := 0 to MAX_TRACEMODEL_POLYS - 1 do
  begin
    LLine := Format('TMPOLY %d', [LIndex]) + GeoVec(AModel.Polys[LIndex].Normal) + Bits(AModel.Polys[LIndex].Dist) +
      GeoVec(AModel.Polys[LIndex].Bounds.Mins) + GeoVec(AModel.Polys[LIndex].Bounds.Maxs) +
      Format(' %d', [AModel.Polys[LIndex].NumEdges]);
    for LEdge := 0 to MAX_TRACEMODEL_POLYEDGES - 1 do
      LLine := LLine + Format(' %d', [AModel.Polys[LIndex].Edges[LEdge]]);
    FLines.Add(LLine);
  end;
end;

procedure TD3SaveGameScenarioRunner.PrintDict;
var
  LIndex: Integer;
  LPair: TIdKeyValue;
begin
  FLines.Add(Format('DICT %d', [FDict.GetNumKeyVals]));
  for LIndex := 0 to FDict.GetNumKeyVals - 1 do
  begin
    FDict.TryGetKeyVal(LIndex, LPair);
    FLines.Add(Format('KV ''%s'' ''%s''', [string(LPair.Key), string(LPair.Value)]));
  end;
end;

function TD3SaveGameScenarioRunner.RunWrite(const ACommand: string): Boolean;
var
  LPoints: TArray<TIdVec5>;
  LIndex: Integer;
  LUsercmd: TD3Usercmd;
  LTrace: TCollisionTrace;
  LModel: TTraceModel;
  LBounds: TGeoBounds;
begin
  Result := True;
  if ACommand = 'int' then
    FSave.WriteInt(Int(1))
  else if ACommand = 'joint' then
    FSave.WriteJoint(Int(1))
  else if ACommand = 'short' then
    FSave.WriteShort(SmallInt(Int(1)))
  else if ACommand = 'byte' then
    FSave.WriteByte(Byte(Int(1)))
  else if ACommand = 'schar' then
    FSave.WriteSignedChar(ShortInt(Int(1)))
  else if ACommand = 'float' then
    FSave.WriteFloat(Num(1))
  else if ACommand = 'bool' then
    FSave.WriteBool(Int(1) <> 0)
  else if ACommand = 'string' then
    FSave.WriteString(AnsiString(FRest))
  else if ACommand = 'vec2' then
    FSave.WriteVec2(TIdVec2.Create(Num(1), Num(2)))
  else if ACommand = 'vec3' then
    FSave.WriteVec3(Vec(1))
  else if ACommand = 'vec4' then
    FSave.WriteVec4(TIdVec4.Create(Num(1), Num(2), Num(3), Num(4)))
  else if ACommand = 'vec6' then
    FSave.WriteVec6(TIdVec6.Create(Num(1), Num(2), Num(3), Num(4), Num(5), Num(6)))
  else if ACommand = 'bounds' then
    FSave.WriteBounds(TGeoBounds.Make(Geo(1), Geo(4)))
  else if ACommand = 'mat3' then
    FSave.WriteMat3(TIdMat3.Create(Vec(1), Vec(4), Vec(7)))
  else if ACommand = 'angles' then
    FSave.WriteAngles(TIdAngles.Create(Num(1), Num(2), Num(3)))
  else if ACommand = 'winding' then
  begin
    SetLength(LPoints, Int(1));
    for LIndex := 0 to High(LPoints) do
    begin
      LPoints[LIndex].X := Num(2 + LIndex * 5);
      LPoints[LIndex].Y := Num(3 + LIndex * 5);
      LPoints[LIndex].Z := Num(4 + LIndex * 5);
      LPoints[LIndex].S := Num(5 + LIndex * 5);
      LPoints[LIndex].T := Num(6 + LIndex * 5);
    end;
    FSave.WriteWinding(LPoints);
  end
  else if ACommand = 'material' then
    FSave.WriteMaterial(AnsiString(Word(1)))
  else if ACommand = 'usercmd' then
  begin
    LUsercmd := Default(TD3Usercmd);
    LUsercmd.GameFrame := Int(1);
    LUsercmd.GameTime := Int(2);
    LUsercmd.DuplicateCount := Int(3);
    LUsercmd.Buttons := Byte(Int(4));
    LUsercmd.ForwardMove := ShortInt(Int(5));
    LUsercmd.RightMove := ShortInt(Int(6));
    LUsercmd.UpMove := ShortInt(Int(7));
    LUsercmd.Angles[0] := SmallInt(Int(8));
    LUsercmd.Angles[1] := SmallInt(Int(9));
    LUsercmd.Angles[2] := SmallInt(Int(10));
    LUsercmd.Mx := SmallInt(Int(11));
    LUsercmd.My := SmallInt(Int(12));
    LUsercmd.Impulse := ShortInt(Int(13));
    LUsercmd.Flags := Byte(Int(14));
    LUsercmd.Sequence := Int(15);
    FSave.WriteUsercmd(LUsercmd);
  end
  else if ACommand = 'trace' then
  begin
    LTrace := Default(TCollisionTrace);
    LTrace.Fraction := Num(1);
    LTrace.EndPos := Geo(2);
    LTrace.EndAxis.Rows[0] := Geo(5);
    LTrace.EndAxis.Rows[1] := Geo(8);
    LTrace.EndAxis.Rows[2] := Geo(11);
    LTrace.C.ContactType := TContactType(Int(14));
    LTrace.C.Point := Geo(15);
    LTrace.C.Normal := Geo(18);
    LTrace.C.Dist := Num(21);
    LTrace.C.Contents := Int(22);
    LTrace.C.Material := Material(Word(23));
    LTrace.C.ModelFeature := Int(24);
    LTrace.C.TrmFeature := Int(25);
    LTrace.C.EntityNum := Int(26);
    LTrace.C.Id := Int(27);
    FSave.WriteTrace(LTrace);
  end
  else if ACommand = 'tracemodel' then
  begin
    LBounds := TGeoBounds.Make(Geo(2), Geo(5));
    LModel := TTraceModel.Create;
    try
      if Word(1) = 'octahedron' then
        LModel.SetupOctahedron(LBounds)
      else
        LModel.SetupBox(LBounds);
      FSave.WriteTraceModel(LModel);
    finally
      LModel.Free;
    end;
  end
  else if ACommand = 'buildnumber' then
    FSave.WriteBuildNumber(Int(1))
  else if ACommand = 'dict' then
    FSave.WriteDict(FDict)
  else if ACommand = 'nulldict' then
    FSave.WriteDict(nil)
  else
    Result := False;
end;

function TD3SaveGameScenarioRunner.RunObjects(const ACommand: string): Boolean;
var
  LObject: TD3Class;
  LBytes: PByte;
  LLine: string;
  LIndex: Integer;
  LByte: Integer;
begin
  Result := True;
  if ACommand = 'dictset' then
    FDict.SetValue(AnsiString(Word(1)), AnsiString(Word(2)))
  else if ACommand = 'dictdel' then
    FDict.Delete(AnsiString(Word(1)))
  else if ACommand = 'dictclear' then
    FDict.Clear
  else if ACommand = 'new' then
  begin
    LObject := TD3Class(FRig.Classes.CreateInstance(AnsiString(Word(2))));
    FObjectIds.Add(Word(1));
    FObjects.Add(LObject);
  end
  else if ACommand = 'seta' then
  begin
    LObject := Obj(Word(1));
    if LObject is TTestSaveA then
      TTestSaveA(LObject).A := Int(2)
    else
      TTestSaveEntity(LObject).A := Int(2);
  end
  else if ACommand = 'setc' then
    TTestSaveC(Obj(Word(1))).C := Num(2)
  else if ACommand = 'setname' then
    TTestSaveC(Obj(Word(1))).Name := AnsiString(FRest.Substring(FRest.IndexOf(' ') + 1))
  else if ACommand = 'link' then
    TTestSaveA(Obj(Word(1))).Link := Obj(Word(2))
  else if ACommand = 'add' then
    FSave.AddObject(Obj(Word(1)))
  else if ACommand = 'objectlist' then
    FSave.WriteObjectList
  else if ACommand = 'object' then
    FSave.WriteObject(Obj(Word(1)))
  else if ACommand = 'static' then
    FSave.WriteStaticObject(Obj(Word(1)))
  else if ACommand = 'close' then
    FSave.Close
  else if ACommand = 'dump' then
  begin
    FLines.Add(Format('BYTES %d', [FWriteStream.Size]));
    LBytes := FWriteStream.Memory;
    LIndex := 0;
    while LIndex < FWriteStream.Size do
    begin
      LLine := 'HEX';
      for LByte := LIndex to LIndex + 31 do
        if LByte < FWriteStream.Size then
          LLine := LLine + ' ' + IntToHex(LBytes[LByte], 2);
      FLines.Add(LLine);
      Inc(LIndex, 32);
    end;
  end
  else if ACommand = 'free' then
  begin
    for LObject in FObjects do
      LObject.Free;
    FObjects.Clear;
    FObjectIds.Clear;
  end
  else
    Result := False;
end;

function TD3SaveGameScenarioRunner.RunRead(const ACommand: string): Boolean;
var
  LLine: string;
  LIndex: Integer;
  LPoints: TArray<TIdVec5>;
  LUsercmd: TD3Usercmd;
  LModel: TTraceModel;
  LVec4: TIdVec4;
  LVec6: TIdVec6;
  LMat: TIdMat3;
  LBounds: TGeoBounds;
  LAngles: TIdAngles;
  LVec2: TIdVec2;
  LName: AnsiString;
  LString: AnsiString;
begin
  Result := True;
  if (ACommand = 'rint') or (ACommand = 'rjoint') then
  begin
    if ACommand = 'rint' then
      LIndex := FRestore.ReadInt
    else
      LIndex := FRestore.ReadJoint;
    FLines.Add(Format('INT %d', [LIndex]));
  end
  else if ACommand = 'rshort' then
    FLines.Add(Format('INT %d', [FRestore.ReadShort]))
  else if ACommand = 'rbyte' then
    FLines.Add(Format('INT %d', [FRestore.ReadByte]))
  else if ACommand = 'rschar' then
    FLines.Add(Format('INT %d', [FRestore.ReadSignedChar]))
  else if ACommand = 'rfloat' then
    FLines.Add('FLOAT' + Bits(FRestore.ReadFloat))
  else if ACommand = 'rbool' then
    FLines.Add(Format('BOOL %d', [Ord(FRestore.ReadBool)]))
  else if ACommand = 'rstring' then
  begin
    LString := FRestore.ReadString;
    FLines.Add(Format('STRING %d ''%s''', [Length(LString), string(LString)]));
  end
  else if ACommand = 'rvec2' then
  begin
    LVec2 := FRestore.ReadVec2;
    FLines.Add('VEC' + Bits(LVec2.X) + Bits(LVec2.Y));
  end
  else if ACommand = 'rvec3' then
    FLines.Add('VEC' + IdVec(FRestore.ReadVec3))
  else if ACommand = 'rvec4' then
  begin
    LVec4 := FRestore.ReadVec4;
    FLines.Add('VEC' + Bits(LVec4.X) + Bits(LVec4.Y) + Bits(LVec4.Z) + Bits(LVec4.W));
  end
  else if ACommand = 'rvec6' then
  begin
    LVec6 := FRestore.ReadVec6;
    LLine := 'VEC';
    for LIndex := 0 to 5 do
      LLine := LLine + Bits(LVec6.P[LIndex]);
    FLines.Add(LLine);
  end
  else if ACommand = 'rbounds' then
  begin
    LBounds := FRestore.ReadBounds;
    FLines.Add('BOUNDS' + GeoVec(LBounds.Mins) + GeoVec(LBounds.Maxs));
  end
  else if ACommand = 'rmat3' then
  begin
    LMat := FRestore.ReadMat3;
    FLines.Add('MAT3' + IdVec(LMat.Rows[0]) + IdVec(LMat.Rows[1]) + IdVec(LMat.Rows[2]));
  end
  else if ACommand = 'rangles' then
  begin
    LAngles := FRestore.ReadAngles;
    FLines.Add('ANGLES' + Bits(LAngles.Pitch) + Bits(LAngles.Yaw) + Bits(LAngles.Roll));
  end
  else if ACommand = 'rwinding' then
  begin
    LPoints := FRestore.ReadWinding;
    LLine := Format('WINDING %d', [Length(LPoints)]);
    for LIndex := 0 to High(LPoints) do
      LLine := LLine + Bits(LPoints[LIndex].X) + Bits(LPoints[LIndex].Y) + Bits(LPoints[LIndex].Z) +
        Bits(LPoints[LIndex].S) + Bits(LPoints[LIndex].T);
    FLines.Add(LLine);
  end
  else if ACommand = 'rmaterial' then
  begin
    LName := FRestore.ReadMaterial;
    // declManager->FindMaterial of the collision harness: a name it does not know is textures/solid
    if LName = '' then
      FLines.Add('MATERIAL NULL')
    else
      FLines.Add('MATERIAL ' + FindMaterial(LName).Name);
  end
  else if ACommand = 'rusercmd' then
  begin
    LUsercmd := FRestore.ReadUsercmd;
    FLines.Add(Format('USERCMD %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d', [LUsercmd.GameFrame, LUsercmd.GameTime,
      LUsercmd.DuplicateCount, LUsercmd.Buttons, LUsercmd.ForwardMove, LUsercmd.RightMove, LUsercmd.UpMove,
      LUsercmd.Angles[0], LUsercmd.Angles[1], LUsercmd.Angles[2], LUsercmd.Mx, LUsercmd.My, LUsercmd.Impulse,
      LUsercmd.Flags, LUsercmd.Sequence]));
  end
  else if ACommand = 'rtrace' then
    PrintTrace(FRestore.ReadTrace)
  else if ACommand = 'rtracemodel' then
  begin
    LModel := TTraceModel.Create;
    try
      FRestore.ReadTraceModel(LModel);
      PrintTraceModel(LModel);
    finally
      LModel.Free;
    end;
  end
  else if ACommand = 'rbuildnumber' then
  begin
    FRestore.ReadBuildNumber;
    FLines.Add(Format('BUILD %d', [FRestore.GetBuildNumber]));
  end
  else if ACommand = 'rdict' then
  begin
    FRestore.ReadDict(FDict);
    PrintDict;
  end
  else if ACommand = 'createobjects' then
  begin
    FRestore.CreateObjects;
    for LIndex := 1 to FRestore.ObjectCount - 1 do
      FLines.Add(Format('CREATED %d %s', [LIndex, string(TD3Class(FRestore.ObjectAt(LIndex)).GetClassname)]));
  end
  else if ACommand = 'restoreobjects' then
    FRestore.RestoreObjects
  else if ACommand = 'robject' then
  begin
    LIndex := RestoredIndex(FRestore.ReadObject);
    // ReadObject gives only objects of the list: an index, or nil for 0
    if LIndex > 0 then
      FLines.Add(Format('OBJECT restored %d %s', [LIndex, string(TD3Class(FRestore.ObjectAt(LIndex)).GetClassname)]))
    else
      FLines.Add('OBJECT NULL');
  end
  else if ACommand = 'rstatic' then
    FRestore.ReadStaticObject(Obj(Word(1)))
  else if ACommand = 'state' then
  begin
    for LIndex := 0 to FObjects.Count - 1 do
      PrintState(FObjectIds[LIndex], LIndex + 1, FObjects[LIndex]);
    for LIndex := 1 to FRestore.ObjectCount - 1 do
      PrintState('restored', LIndex, TD3Class(FRestore.ObjectAt(LIndex)));
  end
  else if ACommand = 'deleteobjects' then
    FRestore.DeleteObjects
  else
    Result := False;
end;

procedure TD3SaveGameScenarioRunner.RunCommand(const ACommand: string);
begin
  if ACommand = 'save' then
  begin
    FSave := nil;
    FWriteStream.Clear;
    FSave := TD3SaveGame.Create(FWriteStream, FRig.Classes, nil,
      procedure(const AText: AnsiString)
      begin
        FLines.Add('DPRINT ' + string(AText));
      end);
  end
  else if ACommand = 'restore' then
  begin
    FRestore := nil;
    FReadStream.Clear;
    FReadStream.CopyFrom(FWriteStream, 0);
    FReadStream.Position := 0;
    FRestore := TD3RestoreGame.Create(FReadStream, FRig.Classes, nil, FRig.Printer, FindMaterial);
  end
  else if not (RunWrite(ACommand) or RunObjects(ACommand) or RunRead(ACommand)) then
    FLines.Add('UNKNOWN ' + ACommand);
end;

procedure TD3SaveGameScenarioRunner.Run(const AScenario: TStrings);
var
  LIndex: Integer;
  LLine: string;
  LSpace: Integer;
begin
  for LIndex := 0 to AScenario.Count - 1 do
  begin
    LLine := AScenario[LIndex];
    if (Trim(LLine) = '') or (LLine[1] = '#') then
      Continue;
    FLines.Add('CMD ' + LLine);
    LSpace := LLine.IndexOf(' ');
    if LSpace >= 0 then
      FRest := LLine.Substring(LSpace + 1)
    else
      FRest := '';
    FWords := LLine.Split([' '], TStringSplitOptions.ExcludeEmpty);
    try
      RunCommand(FWords[0]);
    except
      // gameLocal.Error: the command is left; the line is already in the output
      on ED3GameException do
        ;
    end;
  end;
end;

{ TTestD3GameSaveGameParity }

procedure TTestD3GameSaveGameParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3SaveGameScenarioRunner;
  LIndex: Integer;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'savegame\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'savegame\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3SaveGameScenarioRunner.Create;
  try
    LRunner.Run(LScenario);
    for LIndex := 0 to LGolden.Count - 1 do
    begin
      Assert.IsTrue(LIndex < LRunner.Lines.Count, Format('line %d: missing "%s"', [LIndex + 1, LGolden[LIndex]]));
      Assert.AreEqual<string>(LGolden[LIndex], LRunner.Lines[LIndex], Format('line %d', [LIndex + 1]));
    end;
    Assert.AreEqual<Integer>(LGolden.Count, LRunner.Lines.Count, 'number of lines');
  finally
    LRunner.Free;
    LGolden.Free;
    LScenario.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSaveGameParity);

end.
