{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the text maps (UDMF) of a level                        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Udmf.MapLoader;

interface

uses
  System.SysUtils,
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.CommandLine.SaveFileNames.Intf,
  DelphiDoom.Udmf.Types,
  DelphiDoom.Udmf.Intf,
  DelphiDoom.Udmf.Apply.Intf,
  DelphiDoom.Zone.Intf,
  DelphiDoom.Engine.Wad.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf,
  DelphiDoom.Engine.Shutdown.Intf,
  DelphiDoom.Engine.Level.Intf;

type
  /// <summary>
  ///   A map in the UDMF text format for the loading of a level. Prepare converts the TEXTMAP
  ///   with the converter of IdTech1\Udmf, writes the vanilla map and the extra lumps in a PWAD of
  ///   DATA\WADS and loads it at runtime; for a vanilla map it reads the extra lumps (THINGS2,
  ///   SECTORS2...) that are already there. The extra records go in the data of p_udmf.pas,
  ///   that the appliers write in sectors[], lines[], sides[] and segs[]. It was the facade
  ///   p_udmf.pas (UDMF_Check, UDMF_Make*)
  /// </summary>
  TEngineUdmfMapLoader = class(TInterfacedObject, ILevelUdmf)
  strict private
    FConverter: IUdmfConverter;
    FWadServices: IEngineWadServices;
    FLumps: IEngineLumps;
    FZone: IZoneAllocator;
    FSectors: IUdmfMapPartApplier;
    FLines: IUdmfMapPartApplier;
    FSides: IUdmfMapPartApplier;
    FSegs: IUdmfMapPartApplier;
    FSaveFileNames: ISaveFileNames;
    FShutdown: IEngineShutdown;
    procedure CheckRecordSize(const AWhat: string; AEngineSize, ALibrarySize: Integer);
    function LumpIsNamed(ALump: Integer; const AName: string): Boolean;
    function LumpToBytes(ALump: Integer): TBytes;
    function ExtraToMemory(const AData: TBytes): Pointer;
    procedure ClearExtraData;
    procedure ReadExtraLumps(AMapLump: Integer);
    function FindLumpOfMap(AMapLump: Integer; const AName: string): Integer;
    function FindScriptLump(AMapLump: Integer): Integer;
    procedure StoreExtraRecords(const AConverted: IUdmfConvertedMap);
    procedure SaveToVanilla(const AConverted: IUdmfConvertedMap; const AMapName, AFileName: string;
      ABehaviorLump, AScriptLump: Integer);
  public
    /// <summary>
    ///   The records of the converter have to be the ones of this game: the sizes are checked
    ///   (I_Error if they are not); ASaveFileNames puts DATA\ in the working folder of the
    ///   CD-ROM when needed; AShutdown stops the game when a size is wrong
    /// </summary>
    constructor Create(const AConverter: IUdmfConverter; const AWadServices: IEngineWadServices;
      const ASectors, ALines, ASides, ASegs: IUdmfMapPartApplier;
      const ASaveFileNames: ISaveFileNames; const ALumps: IEngineLumps;
      const AZone: IZoneAllocator; const AShutdown: IEngineShutdown);
    /// <summary>
    ///   Prepares map AMapName for loading. For a TEXTMAP map it converts the text, stores the extra records in the
    ///   zone with the level tag, writes the vanilla lumps to a PWAD in DATA\WADS named after the map and the TEXTMAP
    ///   CRC32, loads that file at runtime and returns True. For a vanilla map it only reads the extra lumps (THINGS2
    ///   and similar) and returns False.
    /// </summary>
    function Prepare(const AMapName: string): Boolean;
    /// <summary>
    ///   Writes the extra UDMF data into sides[] through the sides applier. Returns the applier result.
    /// </summary>
    function ApplySides: Boolean;
    /// <summary>
    ///   Writes the extra UDMF data into lines[] through the lines applier. Returns the applier result.
    /// </summary>
    function ApplyLines: Boolean;
    /// <summary>
    ///   Writes the extra UDMF data into segs[] through the segs applier. Returns the applier result.
    /// </summary>
    function ApplySegs: Boolean;
    /// <summary>
    ///   Writes the extra UDMF data into sectors[] through the sectors applier. Returns the applier result.
    /// </summary>
    function ApplySectors: Boolean;
  end;

implementation

uses
  d_delphi,
  doomdata,
  acs,
  m_base,
  p_udmf,
  DelphiDoom.Zone.Types,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Udmf.Namespaces;

const
  // the lumps after the label of the map where BEHAVIOR and SCRIPTS are looked for
  MAX_LUMP_CHECK = 10;
  TEXTMAP_LUMP_NAME = 'TEXTMAP';
  ENDMAP_LUMP_NAME = 'ENDMAP';
  BEHAVIOR_LUMP_NAME = 'BEHAVIOR';

resourcestring
  SRecordSizeMismatch = 'TEngineUdmfMapLoader.Create(): the %s of the engine is %d bytes, the one of the UDMF library %d';

{ TEngineUdmfMapLoader }

constructor TEngineUdmfMapLoader.Create(const AConverter: IUdmfConverter;
  const AWadServices: IEngineWadServices; const ASectors, ALines, ASides, ASegs: IUdmfMapPartApplier;
  const ASaveFileNames: ISaveFileNames; const ALumps: IEngineLumps; const AZone: IZoneAllocator;
  const AShutdown: IEngineShutdown);
begin
  inherited Create;
  if not Assigned(AShutdown) then
    raise EArgumentNilException.Create('AShutdown');
  FShutdown := AShutdown;
  if not Assigned(ASaveFileNames) then
    raise EArgumentNilException.Create('ASaveFileNames');
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create('ALumps');
  if not Assigned(AZone) then
    raise EArgumentNilException.Create('AZone');
  if not Assigned(AConverter) then
    raise EArgumentNilException.Create('AConverter');
  if not Assigned(AWadServices) then
    raise EArgumentNilException.Create('AWadServices');
  if not Assigned(ASectors) then
    raise EArgumentNilException.Create('ASectors');
  if not Assigned(ALines) then
    raise EArgumentNilException.Create('ALines');
  if not Assigned(ASides) then
    raise EArgumentNilException.Create('ASides');
  if not Assigned(ASegs) then
    raise EArgumentNilException.Create('ASegs');

  CheckRecordSize('record of a thing', SizeOf(mapthing_t), AConverter.Profile.Things.BaseSize);
  CheckRecordSize('extra record of a thing', SizeOf(extrathing_t), AConverter.Profile.Things.ExtraSize);
  CheckRecordSize('record of a line', SizeOf(maplinedef_t), AConverter.Profile.Lines.BaseSize);
  CheckRecordSize('extra record of a line', SizeOf(extraline_t), AConverter.Profile.Lines.ExtraSize);
  CheckRecordSize('record of a side', SizeOf(mapsidedef_t), AConverter.Profile.Sides.BaseSize);
  CheckRecordSize('extra record of a side', SizeOf(extraside_t), AConverter.Profile.Sides.ExtraSize);
  CheckRecordSize('record of a vertex', SizeOf(mapvertex_t), AConverter.Profile.Vertexes.BaseSize);
  CheckRecordSize('extra record of a vertex', SizeOf(extravertex_t), AConverter.Profile.Vertexes.ExtraSize);
  CheckRecordSize('record of a sector', SizeOf(mapsector_t), AConverter.Profile.Sectors.BaseSize);
  CheckRecordSize('extra record of a sector', SizeOf(extrasector_t), AConverter.Profile.Sectors.ExtraSize);

  FConverter := AConverter;
  FWadServices := AWadServices;
  FLumps := ALumps;
  FZone := AZone;
  FSectors := ASectors;
  FLines := ALines;
  FSides := ASides;
  FSegs := ASegs;
  FSaveFileNames := ASaveFileNames;
end;

procedure TEngineUdmfMapLoader.CheckRecordSize(const AWhat: string; AEngineSize,
  ALibrarySize: Integer);
begin
  if AEngineSize <> ALibrarySize then
    FShutdown.Fail(Format(SRecordSizeMismatch, [AWhat, AEngineSize, ALibrarySize]));
end;

function TEngineUdmfMapLoader.LumpIsNamed(ALump: Integer; const AName: string): Boolean;
begin
  Result := TDelphiRoutines.strupper(FLumps.NameOf(ALump)) = AName;
end;

function TEngineUdmfMapLoader.LumpToBytes(ALump: Integer): TBytes;
var
  LData: PByteArray;
  LLength: Integer;
begin
  // none if it is not a lump
  Result := nil;
  if ALump > 0 then
  begin
    LData := FLumps.Cache(ALump, ZONE_TAG_STATIC);
    LLength := FLumps.LengthOf(ALump);
    SetLength(Result, LLength);
    if LLength > 0 then
      TDelphiRoutines.memcpy(@Result[0], LData, LLength);
    FZone.FreeBlock(LData);
  end;
end;

function TEngineUdmfMapLoader.ExtraToMemory(const AData: TBytes): Pointer;
begin
  // the extra records live as long as the level
  Result := FZone.Allocate(Length(AData), ZONE_TAG_LEVEL, nil);
  TDelphiRoutines.memcpy(Result, @AData[0], Length(AData));
end;

procedure TEngineUdmfMapLoader.ClearExtraData;
begin
  TUdmfState.hasudmfdata := False;
  TUdmfState.udmfnamespace := '';
  TUdmfState.udmflinetranslate := False;
  TUdmfState.udmfthings := nil;
  TUdmfState.numudmfthings := 0;
  TUdmfState.udmfsectors := nil;
  TUdmfState.numudmfsectors := 0;
  TUdmfState.udmfvertexes := nil;
  TUdmfState.numudmfvertexes := 0;
  TUdmfState.udmflinedefs := nil;
  TUdmfState.numudmflinedefs := 0;
end;

procedure TEngineUdmfMapLoader.ReadExtraLumps(AMapLump: Integer);
begin
  if AMapLump + ML_THINGS2 < FLumps.Count then
    if LumpIsNamed(AMapLump + ML_THINGS2, MLN_THINGS2) then
    begin
      TUdmfState.udmfthings := FLumps.Cache(AMapLump + ML_THINGS2, ZONE_TAG_LEVEL);
      TUdmfState.numudmfthings := FLumps.LengthOf(AMapLump + ML_THINGS2) div SizeOf(extrathing_t);
    end;
  if AMapLump + ML_SECTORS2 < FLumps.Count then
    if LumpIsNamed(AMapLump + ML_SECTORS2, MLN_SECTORS2) then
    begin
      TUdmfState.udmfsectors := FLumps.Cache(AMapLump + ML_SECTORS2, ZONE_TAG_LEVEL);
      TUdmfState.numudmfsectors := FLumps.LengthOf(AMapLump + ML_SECTORS2) div SizeOf(extrasector_t);
    end;
  if AMapLump + ML_VERTEX2 < FLumps.Count then
    if LumpIsNamed(AMapLump + ML_VERTEX2, MLN_VERTEX2) then
    begin
      TUdmfState.udmfvertexes := FLumps.Cache(AMapLump + ML_VERTEX2, ZONE_TAG_LEVEL);
      TUdmfState.numudmfvertexes := FLumps.LengthOf(AMapLump + ML_VERTEX2) div SizeOf(extravertex_t);
    end;
  if AMapLump + ML_LINEDEF2 < FLumps.Count then
    if LumpIsNamed(AMapLump + ML_LINEDEF2, MLN_LINEDEF2) then
    begin
      TUdmfState.udmflinedefs := FLumps.Cache(AMapLump + ML_LINEDEF2, ZONE_TAG_LEVEL);
      TUdmfState.numudmflinedefs := FLumps.LengthOf(AMapLump + ML_LINEDEF2) div SizeOf(extraline_t);
    end;
  if AMapLump + ML_SIDEDEF2 < FLumps.Count then
    if LumpIsNamed(AMapLump + ML_SIDEDEF2, MLN_SIDEDEF2) then
    begin
      TUdmfState.udmfsidedefs := FLumps.Cache(AMapLump + ML_SIDEDEF2, ZONE_TAG_LEVEL);
      TUdmfState.numudmfsidedefs := FLumps.LengthOf(AMapLump + ML_SIDEDEF2) div SizeOf(extraside_t);
    end;
  if AMapLump + ML_NSPACE < FLumps.Count then
    if LumpIsNamed(AMapLump + ML_NSPACE, MLN_NSPACE) then
    begin
      TUdmfState.udmfnamespace := FLumps.TextOf(AMapLump + ML_NSPACE);
      TUdmfState.udmflinetranslate := TUdmfNamespaces.TranslatesLines(TUdmfState.udmfnamespace, _GAME);
    end;
  TUdmfState.hasudmfdata := (TUdmfState.numudmfthings <> 0) and (TUdmfState.numudmfsectors <> 0) and (TUdmfState.numudmfvertexes <> 0) and
    (TUdmfState.numudmflinedefs <> 0) and (TUdmfState.numudmfsidedefs <> 0);
end;

function TEngineUdmfMapLoader.FindLumpOfMap(AMapLump: Integer; const AName: string): Integer;
var
  LLump: Integer;
begin
  Result := -1;
  for LLump := AMapLump + 1 to AMapLump + MAX_LUMP_CHECK do
  begin
    if LLump >= FLumps.Count then
      Break;
    if LumpIsNamed(LLump, ENDMAP_LUMP_NAME) then
      Break;
    if LumpIsNamed(LLump, AName) then
      Exit(LLump);
  end;
end;

function TEngineUdmfMapLoader.FindScriptLump(AMapLump: Integer): Integer;
var
  LLump: Integer;
begin
  Result := -1;
  for LLump := AMapLump + 1 to AMapLump + MAX_LUMP_CHECK do
  begin
    if LLump >= FLumps.Count then
      Break;
    if LumpIsNamed(LLump, ENDMAP_LUMP_NAME) then
      Break;
    if TAcsLumpRoutines.acc_isscriptlump(LLump) then
      Exit(LLump);
  end;
end;

procedure TEngineUdmfMapLoader.StoreExtraRecords(const AConverted: IUdmfConvertedMap);
begin
  TUdmfState.numudmfthings := AConverted.ThingCount;
  if TUdmfState.numudmfthings > 0 then
    TUdmfState.udmfthings := ExtraToMemory(AConverted.ExtraThings);

  TUdmfState.numudmfsectors := AConverted.SectorCount;
  if TUdmfState.numudmfsectors > 0 then
    TUdmfState.udmfsectors := ExtraToMemory(AConverted.ExtraSectors);

  TUdmfState.numudmfvertexes := AConverted.VertexCount;
  if TUdmfState.numudmfvertexes > 0 then
    TUdmfState.udmfvertexes := ExtraToMemory(AConverted.ExtraVertexes);

  TUdmfState.numudmflinedefs := AConverted.LineCount;
  if TUdmfState.numudmflinedefs > 0 then
    TUdmfState.udmflinedefs := ExtraToMemory(AConverted.ExtraLines);

  TUdmfState.numudmfsidedefs := AConverted.SideCount;
  if TUdmfState.numudmfsidedefs > 0 then
    TUdmfState.udmfsidedefs := ExtraToMemory(AConverted.ExtraSides);
end;

procedure TEngineUdmfMapLoader.SaveToVanilla(const AConverted: IUdmfConvertedMap;
  const AMapName, AFileName: string; ABehaviorLump, AScriptLump: Integer);
var
  LBuilder: IWadBuilder;
  LLumps: TArray<TUdmfLump>;
  LIndex: Integer;
begin
  // the lumps of a vanilla map, then the extra ones
  LLumps := AConverted.GetLumps(AMapName, LumpToBytes(ABehaviorLump), LumpToBytes(AScriptLump));
  LBuilder := FWadServices.CreateBuilder(TWadKind.PWad);
  for LIndex := 0 to Length(LLumps) - 1 do
    LBuilder.AddLump(LLumps[LIndex].Name, LLumps[LIndex].Data);
  LBuilder.SaveToFile(AFileName);
end;

function TEngineUdmfMapLoader.Prepare(const AMapName: string): Boolean;
var
  LConverted: IUdmfConvertedMap;
  LMapLump: Integer;
  LTextLump: Integer;
  LWadFileName: string;
  LBehaviorLump: Integer;
  LScriptLump: Integer;
begin
  ClearExtraData;

  LMapLump := FLumps.GetNumForName(AMapName);
  if (LMapLump < 0) or (LMapLump >= FLumps.Count - 1) then
    Exit(False);

  if not LumpIsNamed(LMapLump + 1, TEXTMAP_LUMP_NAME) then
  begin
    ReadExtraLumps(LMapLump);
    Exit(False);
  end;

  LBehaviorLump := FindLumpOfMap(LMapLump, BEHAVIOR_LUMP_NAME);
  LScriptLump := FindScriptLump(LMapLump);

  LTextLump := LMapLump + 1;
  LWadFileName := FSaveFileNames.ResolveName('DATA\');
  TDelphiRoutines.MkDir(LWadFileName);
  LWadFileName := LWadFileName + 'WADS\';
  TDelphiRoutines.MkDir(LWadFileName);
  LWadFileName := LWadFileName + AMapName + '_' + FLumps.Crc32Of(LTextLump) + '.wad';

  LConverted := FConverter.Convert(FLumps.TextOf(LTextLump));
  StoreExtraRecords(LConverted);
  SaveToVanilla(LConverted, AMapName, LWadFileName, LBehaviorLump, LScriptLump);
  TUdmfState.udmfnamespace := LConverted.Namespace;
  TUdmfState.udmflinetranslate := TUdmfNamespaces.TranslatesLines(TUdmfState.udmfnamespace, _GAME);

  FLumps.RuntimeLoadFile(LWadFileName);

  TUdmfState.hasudmfdata := True;
  Result := True;
end;

function TEngineUdmfMapLoader.ApplySides: Boolean;
begin
  Result := FSides.Apply;
end;

function TEngineUdmfMapLoader.ApplyLines: Boolean;
begin
  Result := FLines.Apply;
end;

function TEngineUdmfMapLoader.ApplySegs: Boolean;
begin
  Result := FSegs.Apply;
end;

function TEngineUdmfMapLoader.ApplySectors: Boolean;
begin
  Result := FSectors.Apply;
end;

end.
