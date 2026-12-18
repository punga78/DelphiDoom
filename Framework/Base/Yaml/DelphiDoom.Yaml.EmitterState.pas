{******************************************************************************}
{                                                                              }
{  DelphiDoom: yaml library - the state of the emitter                         }
{  Port of yaml-cpp 0.7.0 (MIT, Jesse Beder): see Framework\Base\Yaml\README.md }
{  (emitterstate.cpp and setting.h, with their quirks: see the README)         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Yaml.EmitterState;

{$I DelphiDoom.Yaml.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Yaml.Types;

type
  TYamlFormatScope = (fsLocal, fsGlobal);
  TYamlGroupType = (gtNoType, gtSeq, gtMap);
  TYamlFlowType = (ftNoType, ftFlow, ftBlock);
  TYamlEmitterNodeType = (entNoType, entProperty, entScalar, entFlowSeq, entBlockSeq, entFlowMap, entBlockMap);

  TYamlSettingId = (
    siCharset, siStringFormat, siBoolFormat, siBoolLengthFormat, siBoolCaseFormat, siNullFormat, siIntFormat,
    siIndent, siPreCommentIndent, siPostCommentIndent, siSeqFormat, siMapFormat, siMapKeyFormat,
    siFloatPrecision, siDoublePrecision);

  /// <summary>
  ///   SettingChanges: the old values of settings changed for a while. Restore puts them back in the order they
  ///   were pushed (like yaml-cpp: with two changes of the same setting the first old value comes back last
  ///   only if it was pushed last, i.e. the result is the second old value); Clear restores and forgets
  /// </summary>
  TYamlSettingChanges = class
  strict private
    type
      TChange = record
        Id: TYamlSettingId;
        OldValue: Int64;
      end;
  strict private
    FChanges: TList<TChange>;
    FValues: ^TArray<Int64>;
  public
    /// <summary>
    /// Creates the change list over AValues, the setting array that Restore writes back into.
    /// </summary>
    constructor Create(AValues: Pointer);
    destructor Destroy; override;
    /// <summary>
    /// Records that setting AId was changed and had AOldValue before.
    /// </summary>
    procedure Push(AId: TYamlSettingId; AOldValue: Int64);
    /// <summary>
    /// Writes the recorded old values back, in the order they were pushed; the list is kept.
    /// </summary>
    procedure Restore;
    /// <summary>
    /// Restores the recorded old values and then forgets them.
    /// </summary>
    procedure Clear;
    /// <summary>operator=(SettingChanges&amp;&amp;): clear this one, take the changes of AOther</summary>
    procedure MoveFrom(AOther: TYamlSettingChanges);
  end;

  /// <summary>EmitterState</summary>
  TYamlEmitterState = class
  strict private
    type
      TGroup = class
      public
        GroupType: TYamlGroupType;
        FlowType: TYamlFlowType;
        Indent: Integer;
        ChildCount: Integer;
        LongKey: Boolean;
        Settings: TYamlSettingChanges;
        constructor Create(AType: TYamlGroupType; AValues: Pointer);
        destructor Destroy; override;
        function NodeType: TYamlEmitterNodeType;
      end;
  strict private
    FIsGood: Boolean;
    FLastError: TYamlText;
    FValues: TArray<Int64>;
    FModifiedSettings: TYamlSettingChanges;
    FGlobalModifiedSettings: TYamlSettingChanges;
    FGroups: TObjectList<TGroup>;
    FCurIndent: Integer;
    FHasAnchor: Boolean;
    FHasAlias: Boolean;
    FHasTag: Boolean;
    FHasNonContent: Boolean;
    FDocCount: Integer;
    procedure SetValue(AId: TYamlSettingId; AValue: Int64; AScope: TYamlFormatScope);
    function GetManip(AId: TYamlSettingId): TYamlManip;
    procedure StartedNode;
  public
    /// <summary>
    /// Creates the state with the yaml-cpp defaults: indent 2, comment indents 2 and 1, block style,
    /// float precision 9, double precision 17, "true/false" booleans, "~" for null.
    /// </summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    /// False once SetError has been called.
    /// </summary>
    function Good: Boolean;
    /// <summary>
    /// The message of the error that made Good false; empty before any error.
    /// </summary>
    function GetLastError: TYamlText;
    /// <summary>
    /// Marks the emitter as failed and keeps AError as its message (a later call overwrites it).
    /// </summary>
    procedure SetError(const AError: TYamlText);
    /// <summary>
    /// Records that an anchor was written for the node being started.
    /// </summary>
    procedure SetAnchor;
    /// <summary>
    /// Records that an alias was written for the node being started.
    /// </summary>
    procedure SetAlias;
    /// <summary>
    /// Records that a tag was written for the node being started.
    /// </summary>
    procedure SetTag;
    /// <summary>
    /// Records that something that is not content (for example a comment) was written for the node.
    /// </summary>
    procedure SetNonContent;
    /// <summary>
    /// Marks the innermost group as having a long (explicit "?") key; no effect outside a group.
    /// </summary>
    procedure SetLongKey;
    /// <summary>
    /// Makes the innermost group a flow group; no effect outside a group.
    /// </summary>
    procedure ForceFlow;
    /// <summary>
    /// Clears the anchor, tag and non-content flags at the start of a document.
    /// </summary>
    procedure StartedDoc;
    /// <summary>
    /// Clears the anchor, tag and non-content flags at the end of a document.
    /// </summary>
    procedure EndedDoc;
    /// <summary>
    /// Counts a scalar as a child of the current group (or document) and drops the local settings.
    /// </summary>
    procedure StartedScalar;
    /// <summary>
    /// Opens a group of AType: counts it as a child, adds the parent indent to the current one and
    /// adopts the local settings. Its style comes from the current flow setting.
    /// </summary>
    procedure StartedGroup(AType: TYamlGroupType);
    /// <summary>
    /// Closes the innermost group and restores the indent and the settings it had changed.
    /// Sets an error when there is no group, the type differs, or an anchor or tag is still pending.
    /// </summary>
    procedure EndedGroup(AType: TYamlGroupType);
    /// <summary>
    /// The node type a new group of AType would have: flow if the parent is flow or the setting says so.
    /// </summary>
    function NextGroupType(AType: TYamlGroupType): TYamlEmitterNodeType;
    /// <summary>
    /// Node type of the innermost group; entNoType outside any group.
    /// </summary>
    function CurGroupNodeType: TYamlEmitterNodeType;
    /// <summary>
    /// Type of the innermost group; gtNoType outside any group.
    /// </summary>
    function CurGroupType: TYamlGroupType;
    /// <summary>
    /// Style of the innermost group; ftNoType outside any group.
    /// </summary>
    function CurGroupFlowType: TYamlFlowType;
    /// <summary>
    /// Indent step of the innermost group in spaces; 0 outside any group.
    /// </summary>
    function CurGroupIndent: Integer;
    /// <summary>
    /// Children written so far in the innermost group (documents at top level).
    /// </summary>
    function CurGroupChildCount: Integer;
    /// <summary>
    /// True when the innermost group is writing a long key; False outside any group.
    /// </summary>
    function CurGroupLongKey: Boolean;
    /// <summary>
    /// Indent of the enclosing group's content: the current indent minus the parent's step; 0 at top level.
    /// </summary>
    function LastIndent: Integer;
    /// <summary>
    /// Current indent in spaces.
    /// </summary>
    function CurIndent: Integer;
    /// <summary>
    /// True when an anchor was written for the node being started.
    /// </summary>
    function HasAnchor: Boolean;
    /// <summary>
    /// True when an alias was written for the node being started.
    /// </summary>
    function HasAlias: Boolean;
    /// <summary>
    /// True when a tag was written for the node being started.
    /// </summary>
    function HasTag: Boolean;
    /// <summary>
    /// True when an anchor, a tag or other non-content text has been written for the node.
    /// </summary>
    function HasBegunNode: Boolean;
    /// <summary>
    /// True when an anchor or tag has been written, so the node content has begun.
    /// </summary>
    function HasBegunContent: Boolean;
    /// <summary>
    /// Restores and forgets the settings changed locally for one node.
    /// </summary>
    procedure ClearModifiedSettings;
    /// <summary>
    /// Restores the settings changed globally, in the order they were changed.
    /// </summary>
    /// <remarks>As in yaml-cpp the stored old value is the new one, so this does not undo a global change.</remarks>
    procedure RestoreGlobalModifiedSettings;
    /// <summary>
    /// Applies AValue as a local change to whichever setting it belongs to; unrelated settings ignore it.
    /// </summary>
    procedure SetLocalValue(AValue: TYamlManip);
    /// <summary>
    /// Sets the non-ASCII policy; False and no change unless AValue is a charset manipulator.
    /// </summary>
    function SetOutputCharset(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current non-ASCII policy (emit, escape or JSON escape).
    /// </summary>
    function GetOutputCharset: TYamlManip;
    /// <summary>
    /// Sets the string quoting; False and no change unless AValue is auto, single, double or literal.
    /// </summary>
    function SetStringFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current string quoting manipulator.
    /// </summary>
    function GetStringFormat: TYamlManip;
    /// <summary>
    /// Sets the boolean words; False and no change unless AValue is on/off, true/false or yes/no.
    /// </summary>
    function SetBoolFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current boolean word set.
    /// </summary>
    function GetBoolFormat: TYamlManip;
    /// <summary>
    /// Sets long or short booleans (true or t); False and no change otherwise.
    /// </summary>
    function SetBoolLengthFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current boolean length manipulator.
    /// </summary>
    function GetBoolLengthFormat: TYamlManip;
    /// <summary>
    /// Sets the case of booleans (upper, lower, camel); False and no change otherwise.
    /// </summary>
    function SetBoolCaseFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current boolean case manipulator.
    /// </summary>
    function GetBoolCaseFormat: TYamlManip;
    /// <summary>
    /// Sets the null spelling (lower, upper, camel or tilde); False and no change otherwise.
    /// </summary>
    function SetNullFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current null spelling manipulator.
    /// </summary>
    function GetNullFormat: TYamlManip;
    /// <summary>
    /// Sets the integer base (decimal, hex or octal); False and no change otherwise.
    /// </summary>
    function SetIntFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current integer base manipulator.
    /// </summary>
    function GetIntFormat: TYamlManip;
    /// <summary>
    /// Sets the indent step; False and no change when AValue is 0 or 1.
    /// </summary>
    function SetIndent(AValue: NativeUInt; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current indent step in spaces.
    /// </summary>
    function GetIndent: Integer;
    /// <summary>
    /// Sets the spaces before a trailing comment; False and no change when AValue is 0.
    /// </summary>
    function SetPreCommentIndent(AValue: NativeUInt; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current spaces before a trailing comment.
    /// </summary>
    function GetPreCommentIndent: Integer;
    /// <summary>
    /// Sets the spaces after the comment mark; False and no change when AValue is 0.
    /// </summary>
    function SetPostCommentIndent(AValue: NativeUInt; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current spaces after the comment mark.
    /// </summary>
    function GetPostCommentIndent: Integer;
    /// <summary>
    /// Sets block or flow for sequences or maps; False and no change unless AValue is block or flow.
    /// </summary>
    function SetFlowType(AGroupType: TYamlGroupType; AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The effective style for a new group: flow inside a flow group, else the setting for AGroupType.
    /// </summary>
    function GetFlowType(AGroupType: TYamlGroupType): TYamlManip;
    /// <summary>
    /// Sets the map key format (auto or long key); False and no change otherwise.
    /// </summary>
    function SetMapKeyFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current map key format manipulator.
    /// </summary>
    function GetMapKeyFormat: TYamlManip;
    /// <summary>
    /// Sets the single precision in significant digits; False and no change when AValue is above 9.
    /// </summary>
    function SetFloatPrecision(AValue: NativeUInt; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current single precision in significant digits.
    /// </summary>
    function GetFloatPrecision: Integer;
    /// <summary>
    /// Sets the double precision in significant digits; False and no change when AValue is above 17.
    /// </summary>
    function SetDoublePrecision(AValue: NativeUInt; AScope: TYamlFormatScope): Boolean;
    /// <summary>
    /// The current double precision in significant digits.
    /// </summary>
    function GetDoublePrecision: Integer;
  end;

implementation

{ TYamlSettingChanges }

constructor TYamlSettingChanges.Create(AValues: Pointer);
begin
  inherited Create;
  FValues := AValues;
  FChanges := TList<TChange>.Create;
end;

destructor TYamlSettingChanges.Destroy;
begin
  Clear;
  FChanges.Free;
  inherited Destroy;
end;

procedure TYamlSettingChanges.Push(AId: TYamlSettingId; AOldValue: Int64);
var
  LChange: TChange;
begin
  LChange.Id := AId;
  LChange.OldValue := AOldValue;
  FChanges.Add(LChange);
end;

procedure TYamlSettingChanges.Restore;
var
  LChange: TChange;
begin
  for LChange in FChanges do
    FValues^[Ord(LChange.Id)] := LChange.OldValue;
end;

procedure TYamlSettingChanges.Clear;
begin
  Restore;
  FChanges.Clear;
end;

procedure TYamlSettingChanges.MoveFrom(AOther: TYamlSettingChanges);
var
  LTemp: TList<TChange>;
begin
  if AOther = Self then
    Exit;
  Clear;
  LTemp := FChanges;
  FChanges := AOther.FChanges;
  AOther.FChanges := LTemp;
end;

{ TYamlEmitterState.TGroup }

constructor TYamlEmitterState.TGroup.Create(AType: TYamlGroupType; AValues: Pointer);
begin
  inherited Create;
  GroupType := AType;
  FlowType := ftNoType;
  Settings := TYamlSettingChanges.Create(AValues);
end;

destructor TYamlEmitterState.TGroup.Destroy;
begin
  Settings.Free;
  inherited Destroy;
end;

function TYamlEmitterState.TGroup.NodeType: TYamlEmitterNodeType;
begin
  if GroupType = gtSeq then
  begin
    if FlowType = ftFlow then
      Result := entFlowSeq
    else
      Result := entBlockSeq;
  end
  else
  begin
    if FlowType = ftFlow then
      Result := entFlowMap
    else
      Result := entBlockMap;
  end;
end;

{ TYamlEmitterState }

constructor TYamlEmitterState.Create;
begin
  inherited Create;
  FIsGood := True;
  SetLength(FValues, Ord(High(TYamlSettingId)) + 1);
  FValues[Ord(siCharset)] := Ord(ymEmitNonAscii);
  FValues[Ord(siStringFormat)] := Ord(ymAuto);
  FValues[Ord(siBoolFormat)] := Ord(ymTrueFalseBool);
  FValues[Ord(siBoolLengthFormat)] := Ord(ymLongBool);
  FValues[Ord(siBoolCaseFormat)] := Ord(ymLowerCase);
  FValues[Ord(siNullFormat)] := Ord(ymTildeNull);
  FValues[Ord(siIntFormat)] := Ord(ymDec);
  FValues[Ord(siIndent)] := 2;
  FValues[Ord(siPreCommentIndent)] := 2;
  FValues[Ord(siPostCommentIndent)] := 1;
  FValues[Ord(siSeqFormat)] := Ord(ymBlock);
  FValues[Ord(siMapFormat)] := Ord(ymBlock);
  FValues[Ord(siMapKeyFormat)] := Ord(ymAuto);
  FValues[Ord(siFloatPrecision)] := 9;   // numeric_limits<float>::max_digits10
  FValues[Ord(siDoublePrecision)] := 17; // numeric_limits<double>::max_digits10
  FModifiedSettings := TYamlSettingChanges.Create(@FValues);
  FGlobalModifiedSettings := TYamlSettingChanges.Create(@FValues);
  FGroups := TObjectList<TGroup>.Create(True);
end;

destructor TYamlEmitterState.Destroy;
begin
  FGroups.Free;
  FGlobalModifiedSettings.Free;
  FModifiedSettings.Free;
  inherited Destroy;
end;

function TYamlEmitterState.Good: Boolean;
begin
  Result := FIsGood;
end;

function TYamlEmitterState.GetLastError: TYamlText;
begin
  Result := FLastError;
end;

procedure TYamlEmitterState.SetError(const AError: TYamlText);
begin
  FIsGood := False;
  FLastError := AError;
end;

procedure TYamlEmitterState.SetAnchor;
begin
  FHasAnchor := True;
end;

procedure TYamlEmitterState.SetAlias;
begin
  FHasAlias := True;
end;

procedure TYamlEmitterState.SetTag;
begin
  FHasTag := True;
end;

procedure TYamlEmitterState.SetNonContent;
begin
  FHasNonContent := True;
end;

procedure TYamlEmitterState.SetLongKey;
begin
  if FGroups.Count = 0 then
    Exit;
  FGroups.Last.LongKey := True;
end;

procedure TYamlEmitterState.ForceFlow;
begin
  if FGroups.Count = 0 then
    Exit;
  FGroups.Last.FlowType := ftFlow;
end;

procedure TYamlEmitterState.StartedNode;
begin
  if FGroups.Count = 0 then
    Inc(FDocCount)
  else
  begin
    Inc(FGroups.Last.ChildCount);
    if FGroups.Last.ChildCount mod 2 = 0 then
      FGroups.Last.LongKey := False;
  end;
  FHasAnchor := False;
  FHasAlias := False;
  FHasTag := False;
  FHasNonContent := False;
end;

function TYamlEmitterState.NextGroupType(AType: TYamlGroupType): TYamlEmitterNodeType;
begin
  if AType = gtSeq then
  begin
    if GetFlowType(AType) = ymBlock then
      Exit(entBlockSeq);
    Exit(entFlowSeq);
  end;
  if GetFlowType(AType) = ymBlock then
    Exit(entBlockMap);
  Result := entFlowMap;
end;

procedure TYamlEmitterState.StartedDoc;
begin
  FHasAnchor := False;
  FHasTag := False;
  FHasNonContent := False;
end;

procedure TYamlEmitterState.EndedDoc;
begin
  FHasAnchor := False;
  FHasTag := False;
  FHasNonContent := False;
end;

procedure TYamlEmitterState.StartedScalar;
begin
  StartedNode;
  ClearModifiedSettings;
end;

procedure TYamlEmitterState.StartedGroup(AType: TYamlGroupType);
var
  LLastGroupIndent: Integer;
  LGroup: TGroup;
begin
  StartedNode;
  if FGroups.Count = 0 then
    LLastGroupIndent := 0
  else
    LLastGroupIndent := FGroups.Last.Indent;
  Inc(FCurIndent, LLastGroupIndent);
  LGroup := TGroup.Create(AType, @FValues);
  LGroup.Settings.MoveFrom(FModifiedSettings);
  if GetFlowType(AType) = ymBlock then
    LGroup.FlowType := ftBlock
  else
    LGroup.FlowType := ftFlow;
  LGroup.Indent := GetIndent;
  FGroups.Add(LGroup);
end;

procedure TYamlEmitterState.EndedGroup(AType: TYamlGroupType);
var
  LFinished: TGroup;
  LLastIndent: Integer;
begin
  if FGroups.Count = 0 then
  begin
    if AType = gtSeq then
      SetError(SYamlUnexpectedEndSeq)
    else
      SetError(SYamlUnexpectedEndMap);
    Exit;
  end;
  if FHasTag then
    SetError(SYamlInvalidTag);
  if FHasAnchor then
    SetError(SYamlInvalidAnchor);
  // get rid of the current group
  LFinished := FGroups.Extract(FGroups.Last);
  try
    if LFinished.GroupType <> AType then
    begin
      SetError(SYamlUnmatchedGroupTag);
      Exit;
    end;
  finally
    // the group goes away here and puts back the settings changed for it
    LFinished.Free;
  end;
  // reset old settings
  if FGroups.Count = 0 then
    LLastIndent := 0
  else
    LLastIndent := FGroups.Last.Indent;
  Dec(FCurIndent, LLastIndent);
  // some global settings that we changed may have been overridden by a local setting we just popped, so we need to
  // restore them
  FGlobalModifiedSettings.Restore;
  ClearModifiedSettings;
  FHasAnchor := False;
  FHasTag := False;
  FHasNonContent := False;
end;

function TYamlEmitterState.CurGroupNodeType: TYamlEmitterNodeType;
begin
  if FGroups.Count = 0 then
    Exit(entNoType);
  Result := FGroups.Last.NodeType;
end;

function TYamlEmitterState.CurGroupType: TYamlGroupType;
begin
  if FGroups.Count = 0 then
    Result := gtNoType
  else
    Result := FGroups.Last.GroupType;
end;

function TYamlEmitterState.CurGroupFlowType: TYamlFlowType;
begin
  if FGroups.Count = 0 then
    Result := ftNoType
  else
    Result := FGroups.Last.FlowType;
end;

function TYamlEmitterState.CurGroupIndent: Integer;
begin
  if FGroups.Count = 0 then
    Result := 0
  else
    Result := FGroups.Last.Indent;
end;

function TYamlEmitterState.CurGroupChildCount: Integer;
begin
  if FGroups.Count = 0 then
    Result := FDocCount
  else
    Result := FGroups.Last.ChildCount;
end;

function TYamlEmitterState.CurGroupLongKey: Boolean;
begin
  if FGroups.Count = 0 then
    Result := False
  else
    Result := FGroups.Last.LongKey;
end;

function TYamlEmitterState.LastIndent: Integer;
begin
  if FGroups.Count <= 1 then
    Exit(0);
  Result := FCurIndent - FGroups[FGroups.Count - 2].Indent;
end;

function TYamlEmitterState.CurIndent: Integer;
begin
  Result := FCurIndent;
end;

function TYamlEmitterState.HasAnchor: Boolean;
begin
  Result := FHasAnchor;
end;

function TYamlEmitterState.HasAlias: Boolean;
begin
  Result := FHasAlias;
end;

function TYamlEmitterState.HasTag: Boolean;
begin
  Result := FHasTag;
end;

function TYamlEmitterState.HasBegunNode: Boolean;
begin
  Result := FHasAnchor or FHasTag or FHasNonContent;
end;

function TYamlEmitterState.HasBegunContent: Boolean;
begin
  Result := FHasAnchor or FHasTag;
end;

procedure TYamlEmitterState.ClearModifiedSettings;
begin
  FModifiedSettings.Clear;
end;

procedure TYamlEmitterState.RestoreGlobalModifiedSettings;
begin
  FGlobalModifiedSettings.Restore;
end;

procedure TYamlEmitterState.SetValue(AId: TYamlSettingId; AValue: Int64; AScope: TYamlFormatScope);
begin
  case AScope of
    fsLocal:
      begin
        FModifiedSettings.Push(AId, FValues[Ord(AId)]);
        FValues[Ord(AId)] := AValue;
      end;
    fsGlobal:
      begin
        FValues[Ord(AId)] := AValue;
        // this pushes an identity set: restoring does not bring back the old value (as in yaml-cpp)
        FGlobalModifiedSettings.Push(AId, FValues[Ord(AId)]);
        FValues[Ord(AId)] := AValue;
      end;
  end;
end;

function TYamlEmitterState.GetManip(AId: TYamlSettingId): TYamlManip;
begin
  Result := TYamlManip(FValues[Ord(AId)]);
end;

procedure TYamlEmitterState.SetLocalValue(AValue: TYamlManip);
begin
  SetOutputCharset(AValue, fsLocal);
  SetStringFormat(AValue, fsLocal);
  SetBoolFormat(AValue, fsLocal);
  SetBoolCaseFormat(AValue, fsLocal);
  SetBoolLengthFormat(AValue, fsLocal);
  SetNullFormat(AValue, fsLocal);
  SetIntFormat(AValue, fsLocal);
  SetFlowType(gtSeq, AValue, fsLocal);
  SetFlowType(gtMap, AValue, fsLocal);
  SetMapKeyFormat(AValue, fsLocal);
end;

function TYamlEmitterState.SetOutputCharset(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
begin
  Result := AValue in [ymEmitNonAscii, ymEscapeNonAscii, ymEscapeAsJson];
  if Result then
    SetValue(siCharset, Ord(AValue), AScope);
end;

function TYamlEmitterState.GetOutputCharset: TYamlManip;
begin
  Result := GetManip(siCharset);
end;

function TYamlEmitterState.SetStringFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
begin
  Result := AValue in [ymAuto, ymSingleQuoted, ymDoubleQuoted, ymLiteral];
  if Result then
    SetValue(siStringFormat, Ord(AValue), AScope);
end;

function TYamlEmitterState.GetStringFormat: TYamlManip;
begin
  Result := GetManip(siStringFormat);
end;

function TYamlEmitterState.SetBoolFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
begin
  Result := AValue in [ymOnOffBool, ymTrueFalseBool, ymYesNoBool];
  if Result then
    SetValue(siBoolFormat, Ord(AValue), AScope);
end;

function TYamlEmitterState.GetBoolFormat: TYamlManip;
begin
  Result := GetManip(siBoolFormat);
end;

function TYamlEmitterState.SetBoolLengthFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
begin
  Result := AValue in [ymLongBool, ymShortBool];
  if Result then
    SetValue(siBoolLengthFormat, Ord(AValue), AScope);
end;

function TYamlEmitterState.GetBoolLengthFormat: TYamlManip;
begin
  Result := GetManip(siBoolLengthFormat);
end;

function TYamlEmitterState.SetBoolCaseFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
begin
  Result := AValue in [ymUpperCase, ymLowerCase, ymCamelCase];
  if Result then
    SetValue(siBoolCaseFormat, Ord(AValue), AScope);
end;

function TYamlEmitterState.GetBoolCaseFormat: TYamlManip;
begin
  Result := GetManip(siBoolCaseFormat);
end;

function TYamlEmitterState.SetNullFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
begin
  Result := AValue in [ymLowerNull, ymUpperNull, ymCamelNull, ymTildeNull];
  if Result then
    SetValue(siNullFormat, Ord(AValue), AScope);
end;

function TYamlEmitterState.GetNullFormat: TYamlManip;
begin
  Result := GetManip(siNullFormat);
end;

function TYamlEmitterState.SetIntFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
begin
  Result := AValue in [ymDec, ymHex, ymOct];
  if Result then
    SetValue(siIntFormat, Ord(AValue), AScope);
end;

function TYamlEmitterState.GetIntFormat: TYamlManip;
begin
  Result := GetManip(siIntFormat);
end;

function TYamlEmitterState.SetIndent(AValue: NativeUInt; AScope: TYamlFormatScope): Boolean;
begin
  if AValue <= 1 then
    Exit(False);
  SetValue(siIndent, Int64(AValue), AScope);
  Result := True;
end;

function TYamlEmitterState.GetIndent: Integer;
begin
  Result := Integer(FValues[Ord(siIndent)]);
end;

function TYamlEmitterState.SetPreCommentIndent(AValue: NativeUInt; AScope: TYamlFormatScope): Boolean;
begin
  if AValue = 0 then
    Exit(False);
  SetValue(siPreCommentIndent, Int64(AValue), AScope);
  Result := True;
end;

function TYamlEmitterState.GetPreCommentIndent: Integer;
begin
  Result := Integer(FValues[Ord(siPreCommentIndent)]);
end;

function TYamlEmitterState.SetPostCommentIndent(AValue: NativeUInt; AScope: TYamlFormatScope): Boolean;
begin
  if AValue = 0 then
    Exit(False);
  SetValue(siPostCommentIndent, Int64(AValue), AScope);
  Result := True;
end;

function TYamlEmitterState.GetPostCommentIndent: Integer;
begin
  Result := Integer(FValues[Ord(siPostCommentIndent)]);
end;

function TYamlEmitterState.SetFlowType(AGroupType: TYamlGroupType; AValue: TYamlManip;
  AScope: TYamlFormatScope): Boolean;
begin
  Result := AValue in [ymBlock, ymFlow];
  if not Result then
    Exit;
  if AGroupType = gtSeq then
    SetValue(siSeqFormat, Ord(AValue), AScope)
  else
    SetValue(siMapFormat, Ord(AValue), AScope);
end;

function TYamlEmitterState.GetFlowType(AGroupType: TYamlGroupType): TYamlManip;
begin
  if CurGroupFlowType = ftFlow then
    Exit(ymFlow);
  if AGroupType = gtSeq then
    Result := GetManip(siSeqFormat)
  else
    Result := GetManip(siMapFormat);
end;

function TYamlEmitterState.SetMapKeyFormat(AValue: TYamlManip; AScope: TYamlFormatScope): Boolean;
begin
  Result := AValue in [ymAuto, ymLongKey];
  if Result then
    SetValue(siMapKeyFormat, Ord(AValue), AScope);
end;

function TYamlEmitterState.GetMapKeyFormat: TYamlManip;
begin
  Result := GetManip(siMapKeyFormat);
end;

function TYamlEmitterState.SetFloatPrecision(AValue: NativeUInt; AScope: TYamlFormatScope): Boolean;
begin
  if AValue > 9 then
    Exit(False);
  SetValue(siFloatPrecision, Int64(AValue), AScope);
  Result := True;
end;

function TYamlEmitterState.GetFloatPrecision: Integer;
begin
  Result := Integer(FValues[Ord(siFloatPrecision)]);
end;

function TYamlEmitterState.SetDoublePrecision(AValue: NativeUInt; AScope: TYamlFormatScope): Boolean;
begin
  if AValue > 17 then
    Exit(False);
  SetValue(siDoublePrecision, Int64(AValue), AScope);
  Result := True;
end;

function TYamlEmitterState.GetDoublePrecision: Integer;
begin
  Result := Integer(FValues[Ord(siDoublePrecision)]);
end;

end.
