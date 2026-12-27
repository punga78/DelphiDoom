{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer without OpenGL (phase R0) - model table      }
{                                                                              }
{  RE_RegisterModel, R_LoadMD3, R_ModelBounds and R_LerpTag of renderer\       }
{  tr_model.c as data, with the MDR models of ioquake3 (R_RegisterMDR and the  }
{  table of loaders of renderergl1\tr_model.c). Based on the Quake III Arena   }
{  GPL Source Code (id Software) and on ioquake3. Copyright (C) 1999-2005 Id   }
{  Software, Inc. and the ioquake3 contributors. This unit is derived from     }
{  that source code and is therefore available under the GNU General Public   }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Model.Registry;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Logging.Intf, DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Md3Reader.Intf,
  DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3TagLerper.Intf, DelphiDoom.Models.Md4.Intf, DelphiDoom.Models.Md4Reader.Intf,
  DelphiDoom.Models.Mdr.Intf, DelphiDoom.Models.MdrReader.Intf, DelphiDoom.Models.MdrTagLerper.Intf,
  DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Intf;

type
  /// <summary>
  ///   The models a game asks for. A name "*N" is the brush model N of the world; anything else is an md3 or md4 read
  ///   through
  ///   IQ3RenderFiles with its lower levels of detail (name_1.md3, name_2.md3) as RE_RegisterModel does, and the
  ///   shaders its surfaces name are registered, as R_LoadMD3 does with R_FindShader. A model that cannot be read is
  ///   remembered as missing (the C keeps a MOD_BAD entry for the same reason)
  /// </summary>
  /// <remarks>
  ///   A file that starts with "IDP4" is an md4 (R_LoadMD4); it is the model of the handle when it is the file of the
  ///   name itself, as the levels of detail of the name are always ".md3". An md4 has no tags and no bounds (md3[0]
  ///   is NULL in the C) and its levels of detail are inside the file, of which only the first is drawn.
  ///   MDR (ioquake3, only with a reader of MDR): a name that ends in ".mdr" is read by R_RegisterMDR (the file must
  ///   start with "RDM5"); when that fails, the name without the extension is tried as ".md3" as RE_RegisterModel of
  ///   ioquake3 does (IQM is not ported). Any other name takes the path of 1.32 first, then, if nothing was found, the
  ///   name with ".mdr" (ioquake3 tries the other formats in the order iqm, mdr, md3; for a name without extension
  ///   it would try "name.mdr" before "name.md3" and never the name itself: the path of 1.32 is kept as it was).
  ///   The shaders of an mdr are registered after the whole file is read (the C registers them while reading, also
  ///   for a file that it refuses later).
  ///   Not ported: the check of the md3 offsets and byte swapping (the readers check the offsets and raise) and the
  ///   order of the shader indexes. Models of one handle: lod 0 only is kept (the other md3 levels are read to
  ///   register their shaders)
  /// </remarks>
  TQ3ModelRegistry = class(TInterfacedObject, IQ3ModelRegistry)
  strict private
    type
      TEntry = record
        Model: IMd3Model;
        BrushIndex: Integer;
        /// <summary>mod->md3[lod]: the levels of detail that were loaded, nil where the files had none</summary>
        Lods: array[0..Q3_RENDER_MD3_MAX_LODS - 1] of IMd3Model;
        NumLods: Integer;
        Md4: IMd4Model;
        Mdr: IMdrModel;
      end;
  strict private
    FFiles: IQ3RenderFiles;
    FReader: IMd3Reader;
    FMd4Reader: IMd4Reader;
    FMdrReader: IMdrReader;
    FMdrTags: IMdrTagLerper;
    FShaders: IQ3ShaderRegistry;
    FTags: IQ3TagLerper;
    FLog: ILog;
    FWorld: IQ3RenderWorld;
    FHandles: TDictionary<string, Integer>;
    FEntries: TList<TEntry>;
    FMissing: TList<string>;
    function LoadFile(const AFileName, AName: AnsiString; out AModel: IMd3Model; out AMd4: IMd4Model): Boolean;
    function LoadMdr(const AFileName, AName: AnsiString): IMdrModel;
    procedure RegisterMd4Shaders(const AModel: IMd4Model);
    procedure RegisterMdrShaders(const AModel: IMdrModel);
    function LoadMeshEntry(const AName: AnsiString; out AEntry: TEntry): Boolean;
    procedure AddEntry(const AKey: string; const AEntry: TEntry; out AHandle: Integer);
    class function HasMdrExtension(const AName: AnsiString): Boolean; static;
    class function StripExtension(const AName: AnsiString): AnsiString; static;
  public
    /// <summary>
    ///   EArgumentNilException when one of the first five is nil. Without AMdrReader no mdr is read; without
    ///   AMdrTags an mdr has no tags
    /// </summary>
    constructor Create(const AFiles: IQ3RenderFiles; const AReader: IMd3Reader; const AShaders: IQ3ShaderRegistry;
      const ATags: IQ3TagLerper; const AMd4Reader: IMd4Reader; const ALog: ILog = nil;
      const AMdrReader: IMdrReader = nil; const AMdrTags: IMdrTagLerper = nil);
    destructor Destroy; override;
    /// <inheritdoc/>
    function Register(const AName: AnsiString): Integer;
    /// <inheritdoc/>
    procedure SetWorld(const AWorld: IQ3RenderWorld);
    /// <inheritdoc/>
    function GetModel(AHandle: Integer): IMd3Model;
    /// <inheritdoc/>
    function GetMd4(AHandle: Integer): IMd4Model;
    /// <inheritdoc/>
    function GetMdr(AHandle: Integer): IMdrModel;
    /// <inheritdoc/>
    function LodCount(AHandle: Integer): Integer;
    /// <inheritdoc/>
    function GetModelLod(AHandle, ALod: Integer): IMd3Model;
    /// <inheritdoc/>
    function LoadedCount: Integer;
    /// <inheritdoc/>
    function MissingNames: TArray<string>;
    /// <inheritdoc/>
    function BrushIndex(AHandle: Integer): Integer;
    /// <inheritdoc/>
    function ModelBounds(AHandle: Integer; out AMins, AMaxs: TQ3RenderVec3): Boolean;
    /// <inheritdoc/>
    function LerpTag(AHandle, AStartFrame, AEndFrame: Integer; AFraction: Single; const ATagName: AnsiString;
      out AOrigin: TQ3RenderVec3; out AAxis: TQ3RenderAxis): Boolean;
  end;

implementation

uses
  DelphiDoom.Models.Static.Md3.Types, DelphiDoom.Models.Q3Player.Types, DelphiDoom.Models.Md4.Types,
  DelphiDoom.Models.Mdr.Types;

const
  MDR_EXTENSION = '.mdr';
  MD3_EXTENSION = '.md3';

constructor TQ3ModelRegistry.Create(const AFiles: IQ3RenderFiles; const AReader: IMd3Reader;
  const AShaders: IQ3ShaderRegistry; const ATags: IQ3TagLerper; const AMd4Reader: IMd4Reader; const ALog: ILog;
  const AMdrReader: IMdrReader; const AMdrTags: IMdrTagLerper);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  if not Assigned(AReader) then
    raise EArgumentNilException.Create('AReader');
  if not Assigned(AShaders) then
    raise EArgumentNilException.Create('AShaders');
  if not Assigned(ATags) then
    raise EArgumentNilException.Create('ATags');
  if not Assigned(AMd4Reader) then
    raise EArgumentNilException.Create('AMd4Reader');
  FMd4Reader := AMd4Reader;
  FMdrReader := AMdrReader;
  FMdrTags := AMdrTags;
  FFiles := AFiles;
  FReader := AReader;
  FShaders := AShaders;
  FTags := ATags;
  FLog := ALog;
  FHandles := TDictionary<string, Integer>.Create;
  FEntries := TList<TEntry>.Create;
  FMissing := TList<string>.Create;
end;

destructor TQ3ModelRegistry.Destroy;
begin
  FHandles.Free;
  FEntries.Free;
  FMissing.Free;
  inherited Destroy;
end;

procedure TQ3ModelRegistry.SetWorld(const AWorld: IQ3RenderWorld);
var
  LKey: string;
begin
  FWorld := AWorld;
  // R_Init clears tr.models at every level: an inline model that the world before did not have is asked again
  for LKey in FHandles.Keys.ToArray do
    if LKey.StartsWith('*') and (FHandles[LKey] = 0) then
    begin
      FHandles.Remove(LKey);
      FMissing.Remove(LKey);
    end;
end;

procedure TQ3ModelRegistry.RegisterMd4Shaders(const AModel: IMd4Model);
var
  LLod, LSurface: Integer;
  LLevel: TMd4Lod;
begin
  // R_LoadMD4 finds the shader of every surface of every level of detail
  for LLod := 0 to AModel.NumLods - 1 do
  begin
    LLevel := AModel.Lods[LLod];
    for LSurface := 0 to High(LLevel.Surfaces) do
      if LLevel.Surfaces[LSurface].Shader <> '' then
        FShaders.Register(LLevel.Surfaces[LSurface].Shader);
  end;
end;

procedure TQ3ModelRegistry.RegisterMdrShaders(const AModel: IMdrModel);
var
  LLod, LSurface: Integer;
  LLevel: TMdrLod;
begin
  // R_LoadMDR finds the shader of every surface of every level of detail
  for LLod := 0 to AModel.NumLods - 1 do
  begin
    LLevel := AModel.Lods[LLod];
    for LSurface := 0 to High(LLevel.Surfaces) do
      if LLevel.Surfaces[LSurface].Shader <> '' then
        FShaders.Register(LLevel.Surfaces[LSurface].Shader);
  end;
end;

function TQ3ModelRegistry.LoadFile(const AFileName, AName: AnsiString; out AModel: IMd3Model;
  out AMd4: IMd4Model): Boolean;
var
  LData: TBytes;
  LSurface, LShader: Integer;
begin
  AModel := nil;
  AMd4 := nil;
  Result := False;
  if not FFiles.ReadFile(AFileName, LData) then
    Exit;
  try
    if (Length(LData) >= SizeOf(Integer)) and (PInteger(LData)^ = MD4_IDENT) then
    begin
      AMd4 := FMd4Reader.Read(LData, AName);
      RegisterMd4Shaders(AMd4);
      Exit(True);
    end;
    AModel := FReader.Read(LData, string(AName));
  except
    on E: Exception do
    begin
      // RE_RegisterModel warns and goes on to fail the model
      if Assigned(FLog) then
        FLog.Warning(Format('RE_RegisterModel: %s: %s', [string(AName), E.Message]));
      Exit;
    end;
  end;
  for LSurface := 0 to AModel.NumSurfaces - 1 do
    for LShader := 0 to Length(AModel.Surfaces[LSurface].Shaders) - 1 do
      if AModel.Surfaces[LSurface].Shaders[LShader] <> '' then
        FShaders.Register(AModel.Surfaces[LSurface].Shaders[LShader]);
  Result := True;
end;

function TQ3ModelRegistry.LoadMdr(const AFileName, AName: AnsiString): IMdrModel;
var
  LData: TBytes;
begin
  // R_RegisterMDR: the file, its ident, R_LoadMDR
  Result := nil;
  if not Assigned(FMdrReader) or not FFiles.ReadFile(AFileName, LData) then
    Exit;
  try
    if (Length(LData) >= SizeOf(Integer)) and (PInteger(LData)^ = MDR_IDENT) then
      Result := FMdrReader.Read(LData, AFileName);
  except
    on E: EMdrException do
    begin
      // the warning of R_LoadMDR, then the one of R_RegisterMDR below
      if Assigned(FLog) then
        FLog.Warning(E.Message);
      Result := nil;
    end;
  end;
  if not Assigned(Result) then
  begin
    if Assigned(FLog) then
      FLog.Warning(Format('R_RegisterMDR: couldn''t load mdr file %s', [string(AFileName)]));
    Exit;
  end;
  RegisterMdrShaders(Result);
end;

function TQ3ModelRegistry.LoadMeshEntry(const AName: AnsiString; out AEntry: TEntry): Boolean;
var
  LModel: IMd3Model;
  LMd4: IMd4Model;
  LLod: Integer;
  LFileName: AnsiString;
  LDot: Integer;
begin
  AEntry := Default(TEntry);
  AEntry.BrushIndex := -1;
  // lod 0 decides, the lower levels of detail only add their shaders
  for LLod := Q3_RENDER_MD3_MAX_LODS - 1 downto 0 do
  begin
    LFileName := AName;
    if LLod <> 0 then
    begin
      LDot := LastDelimiter('.', string(AName));
      if LDot > 0 then
        LFileName := Copy(AName, 1, LDot - 1);
      LFileName := LFileName + AnsiString(Format('_%d.md3', [LLod]));
    end;
    if not LoadFile(LFileName, AName, LModel, LMd4) then
      Continue;
    if Assigned(LModel) then
    begin
      AEntry.Lods[LLod] := LModel;
      Inc(AEntry.NumLods);
      if LLod = 0 then
        AEntry.Model := LModel;
    end
    else if LLod = 0 then
    begin
      // mod->type = MOD_MD4: the md3 of the other levels are not drawn (mod->md3[0] is NULL)
      AEntry := Default(TEntry);
      AEntry.BrushIndex := -1;
      AEntry.Md4 := LMd4;
    end;
  end;
  Result := Assigned(AEntry.Model) or Assigned(AEntry.Md4);
end;

procedure TQ3ModelRegistry.AddEntry(const AKey: string; const AEntry: TEntry; out AHandle: Integer);
begin
  FEntries.Add(AEntry);
  AHandle := FEntries.Count;
  FHandles.Add(AKey, AHandle);
end;

class function TQ3ModelRegistry.HasMdrExtension(const AName: AnsiString): Boolean;
begin
  Result := SameText(string(Copy(AName, Length(AName) - Length(MDR_EXTENSION) + 1, Length(MDR_EXTENSION))),
    MDR_EXTENSION) and (Length(AName) > Length(MDR_EXTENSION));
end;

class function TQ3ModelRegistry.StripExtension(const AName: AnsiString): AnsiString;
var
  LDot, LSlash: Integer;
begin
  // COM_StripExtension: from the last dot after the last slash
  LDot := LastDelimiter('.', string(AName));
  LSlash := LastDelimiter('/', string(AName));
  if (LDot > 0) and (LDot > LSlash) then
    Result := Copy(AName, 1, LDot - 1)
  else
    Result := AName;
end;

function TQ3ModelRegistry.Register(const AName: AnsiString): Integer;
var
  LKey: string;
  LEntry: TEntry;
  LBrush: Integer;
begin
  Result := 0;
  if (AName = '') or (Length(AName) >= Q3_RENDER_MAX_QPATH) then
    Exit;
  LKey := string(AName);
  if FHandles.TryGetValue(LKey, Result) then
    Exit;
  LEntry := Default(TEntry);
  LEntry.BrushIndex := -1;
  // a brush model of the world: "*1", "*2" ...
  if AName[1] = '*' then
  begin
    LBrush := StrToIntDef(string(Copy(AName, 2, MaxInt)), -1);
    if Assigned(FWorld) and (LBrush >= 0) and (LBrush < FWorld.SubmodelCount) then
    begin
      LEntry.BrushIndex := LBrush;
      AddEntry(LKey, LEntry, Result);
      Exit;
    end;
    FHandles.Add(LKey, 0);
    FMissing.Add(LKey);
    Exit;
  end;
  if Assigned(FMdrReader) and HasMdrExtension(AName) then
  begin
    LEntry.Mdr := LoadMdr(AName, AName);
    if Assigned(LEntry.Mdr) then
    begin
      AddEntry(LKey, LEntry, Result);
      Exit;
    end;
    // the loader failed: the name without the extension with the other formats (ioquake3: iqm, md3)
    if LoadMeshEntry(StripExtension(AName) + MD3_EXTENSION, LEntry) then
    begin
      AddEntry(LKey, LEntry, Result);
      Exit;
    end;
  end
  else
  begin
    if LoadMeshEntry(AName, LEntry) then
    begin
      AddEntry(LKey, LEntry, Result);
      Exit;
    end;
    if Assigned(FMdrReader) then
    begin
      LEntry := Default(TEntry);
      LEntry.BrushIndex := -1;
      LEntry.Mdr := LoadMdr(StripExtension(AName) + MDR_EXTENSION, AName);
      if Assigned(LEntry.Mdr) then
      begin
        AddEntry(LKey, LEntry, Result);
        Exit;
      end;
    end;
  end;
  FHandles.Add(LKey, 0);
  FMissing.Add(LKey);
end;

function TQ3ModelRegistry.GetModel(AHandle: Integer): IMd3Model;
begin
  if (AHandle >= 1) and (AHandle <= FEntries.Count) then
    Result := FEntries[AHandle - 1].Model
  else
    Result := nil;
end;

function TQ3ModelRegistry.GetMd4(AHandle: Integer): IMd4Model;
begin
  if (AHandle >= 1) and (AHandle <= FEntries.Count) then
    Result := FEntries[AHandle - 1].Md4
  else
    Result := nil;
end;

function TQ3ModelRegistry.GetMdr(AHandle: Integer): IMdrModel;
begin
  if (AHandle >= 1) and (AHandle <= FEntries.Count) then
    Result := FEntries[AHandle - 1].Mdr
  else
    Result := nil;
end;

function TQ3ModelRegistry.LodCount(AHandle: Integer): Integer;
begin
  if (AHandle >= 1) and (AHandle <= FEntries.Count) then
    Result := FEntries[AHandle - 1].NumLods
  else
    Result := 0;
end;

function TQ3ModelRegistry.GetModelLod(AHandle, ALod: Integer): IMd3Model;
var
  LEntry: TEntry;
  LLod: Integer;
begin
  Result := nil;
  if (AHandle < 1) or (AHandle > FEntries.Count) then
    Exit;
  LEntry := FEntries[AHandle - 1];
  if ALod < 0 then
    ALod := 0;
  if ALod > High(LEntry.Lods) then
    ALod := High(LEntry.Lods);
  // a level that was not loaded is the next lower one (more detailed) that was
  for LLod := ALod downto 0 do
    if Assigned(LEntry.Lods[LLod]) then
      Exit(LEntry.Lods[LLod]);
  Result := LEntry.Model;
end;

function TQ3ModelRegistry.LoadedCount: Integer;
begin
  Result := FEntries.Count;
end;

function TQ3ModelRegistry.MissingNames: TArray<string>;
begin
  Result := FMissing.ToArray;
end;

function TQ3ModelRegistry.BrushIndex(AHandle: Integer): Integer;
begin
  if (AHandle >= 1) and (AHandle <= FEntries.Count) then
    Result := FEntries[AHandle - 1].BrushIndex
  else
    Result := -1;
end;

function TQ3ModelRegistry.ModelBounds(AHandle: Integer; out AMins, AMaxs: TQ3RenderVec3): Boolean;
var
  LEntry: TEntry;
  LFrame: TMd3Frame;
  LMdrFrame: TMdrFrame;
  LAxis: Integer;
begin
  AMins := Default(TQ3RenderVec3);
  AMaxs := Default(TQ3RenderVec3);
  Result := False;
  if (AHandle < 1) or (AHandle > FEntries.Count) then
    Exit;
  LEntry := FEntries[AHandle - 1];
  if LEntry.BrushIndex >= 0 then
    Exit(Assigned(FWorld) and FWorld.SubmodelBounds(LEntry.BrushIndex, AMins, AMaxs));
  if Assigned(LEntry.Mdr) then
  begin
    // R_ModelBounds of an mdr: the bounds of the first frame
    LMdrFrame := LEntry.Mdr.Frames[0];
    for LAxis := 0 to 2 do
    begin
      AMins[LAxis] := LMdrFrame.BoundsMin[LAxis];
      AMaxs[LAxis] := LMdrFrame.BoundsMax[LAxis];
    end;
    Exit(True);
  end;
  if not Assigned(LEntry.Model) or (LEntry.Model.NumFrames < 1) then
    Exit;
  // R_ModelBounds of a mesh: the bounds of the first frame
  LFrame := LEntry.Model.Frames[0];
  AMins[0] := LFrame.BoundsMin.X;
  AMins[1] := LFrame.BoundsMin.Y;
  AMins[2] := LFrame.BoundsMin.Z;
  AMaxs[0] := LFrame.BoundsMax.X;
  AMaxs[1] := LFrame.BoundsMax.Y;
  AMaxs[2] := LFrame.BoundsMax.Z;
  Result := True;
end;

function TQ3ModelRegistry.LerpTag(AHandle, AStartFrame, AEndFrame: Integer; AFraction: Single;
  const ATagName: AnsiString; out AOrigin: TQ3RenderVec3; out AAxis: TQ3RenderAxis): Boolean;
var
  LOrientation: TQ3Orientation;
  LAxis, LComponent: Integer;
  LEntry: TEntry;
begin
  AOrigin := Default(TQ3RenderVec3);
  AAxis := Default(TQ3RenderAxis);
  Result := False;
  if (AHandle < 1) or (AHandle > FEntries.Count) then
    Exit;
  LEntry := FEntries[AHandle - 1];
  if Assigned(LEntry.Model) then
    Result := FTags.LerpTag(LEntry.Model, AStartFrame, AEndFrame, AFraction, ATagName, LOrientation)
  else if Assigned(LEntry.Mdr) and Assigned(FMdrTags) then
    Result := FMdrTags.LerpTag(LEntry.Mdr, AStartFrame, AEndFrame, AFraction, ATagName, LOrientation)
  else
    Exit;
  AOrigin[0] := LOrientation.Origin.X;
  AOrigin[1] := LOrientation.Origin.Y;
  AOrigin[2] := LOrientation.Origin.Z;
  for LAxis := 0 to 2 do
    for LComponent := 0 to 2 do
      AAxis[LAxis][LComponent] := LOrientation.Axis[LAxis][LComponent];
end;

end.
