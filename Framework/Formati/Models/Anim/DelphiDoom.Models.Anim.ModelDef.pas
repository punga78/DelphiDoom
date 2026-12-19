{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - a definition of a model (idDeclModelDef)    }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software):                          }
{  game\anim\Anim_Blend.cpp (idDeclModelDef). Copyright (C) 1999-2011 id       }
{  Software LLC, a ZeniMax Media company. This unit is derived from the Doom   }
{  3 GPL source code and is therefore available under the GNU General Public   }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Anim.ModelDef;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Geometry.Bounds,
  DelphiDoom.Models.Md5.Intf,
  DelphiDoom.Models.Md5.JointQuat,
  DelphiDoom.Models.Md5.JointMat,
  DelphiDoom.Models.Anim.Types,
  DelphiDoom.Models.Anim.Intf;

type
  /// <summary>
  ///   The data of a MODELDEF: the md5 model and its joints with their channels, the offset, the
  ///   default skin (a name) and the animations. The parser fills it through the methods that are
  ///   not in <c>IModelDef</c>.
  /// </summary>
  TModelDef = class(TInterfacedObject, IModelDef)
  strict private
    FName: AnsiString;
    FModel: IMd5Model;
    FSkinName: AnsiString;
    FOffset: TIdVec3;
    FJoints: TArray<TAnimJointInfo>;
    FJointParents: TArray<Integer>;
    FChannelJoints: array[0..ANIM_NUM_ANIM_CHANNELS - 1] of TArray<Integer>;
    FAnims: TList<IAnim>;
    FDefaulted: Boolean;
    procedure CheckChannel(const AChannel: Integer);
    procedure Clear;
  public
    /// <summary>
    /// An empty, not defaulted definition called AName, with no model, no joints and no anims.
    /// </summary>
    constructor Create(const AName: AnsiString);
    destructor Destroy; override;
    { ---- filling (the parser) }
    /// <summary>MakeDefault: everything cleared and the definition marked as defaulted</summary>
    procedure MakeDefault;
    /// <summary>CopyDecl: this definition becomes a copy of the other one (the anims are cloned)</summary>
    procedure CopyFrom(const AOther: IModelDef);
    /// <summary>The model of the mesh token: sets up the joint hierarchy, all the joints on the channel "all"</summary>
    procedure SetModel(const AModel: IMd5Model);
    /// <summary>
    /// Stores the default skin name as given; nothing is looked up.
    /// </summary>
    procedure SetSkinName(const AValue: AnsiString);
    /// <summary>
    /// Stores the visual offset of the model (the offset token of the definition).
    /// </summary>
    procedure SetOffset(const AValue: TIdVec3);
    /// <summary>
    /// The anims actually stored, so one less than GetNumAnims, which counts the reserved index 0.
    /// </summary>
    function AnimCount: Integer;
    /// <summary>
    /// The anim at the zero based position AIndex in the list. No range check is made here (the
    /// list raises its own exception); unlike GetAnimByIndex it never returns nil.
    /// </summary>
    function GetAnimAt(const AIndex: Integer): IAnim;
    /// <summary>
    /// Appends AAnim at the end; it gets the next one based index.
    /// </summary>
    procedure AddAnim(const AAnim: IAnim);
    /// <summary>
    /// Puts AAnim in place of the anim at the zero based AIndex, keeping the numbering of the others.
    /// An index out of range raises the exception of the list.
    /// </summary>
    procedure ReplaceAnim(const AIndex: Integer; const AAnim: IAnim);
    /// <summary>
    /// Deletes the anim at the zero based AIndex; every later anim moves down by one index.
    /// </summary>
    procedure RemoveAnimAt(const AIndex: Integer);
    /// <summary>Puts a joint on a channel (the joint list of the channel is set by the caller)</summary>
    procedure SetJointChannel(const AJoint, AChannel: Integer);
    /// <summary>
    /// Replaces the joint list of AChannel with AJoints (stored, not copied).
    /// </summary>
    /// <exception cref="EAnimException">AChannel is outside 0..ANIM_NUM_ANIM_CHANNELS - 1.</exception>
    procedure SetChannelJoints(const AChannel: Integer; const AJoints: TArray<Integer>);
    { ---- IModelDef }
    /// <summary>
    /// Name given to Create.
    /// </summary>
    function GetName: AnsiString;
    /// <summary>
    /// The md5 model set by SetModel or inherited by CopyFrom; nil after MakeDefault.
    /// </summary>
    function GetModel: IMd5Model;
    /// <summary>
    /// The stored skin name; empty by default and after MakeDefault.
    /// </summary>
    function GetSkinName: AnsiString;
    /// <summary>
    /// The stored offset; zero by default and after MakeDefault.
    /// </summary>
    function GetOffset: TIdVec3;
    /// <summary>
    /// Length of the joint table, which SetModel sizes to the joints of the model.
    /// </summary>
    function GetNumJoints: Integer;
    /// <summary>
    /// The joint record (number, parent, channel) at AHandle.
    /// </summary>
    /// <exception cref="EAnimException">AHandle is negative or not below NumJoints.</exception>
    function GetJointInfo(const AHandle: Integer): TAnimJointInfo;
    /// <summary>
    /// The array of parent indexes built by SetModel, returned without copying.
    /// </summary>
    function GetJointParents: TArray<Integer>;
    /// <summary>
    /// Stored anims plus one: anim numbers are one based, 0 stands for 'no anim'.
    /// </summary>
    function GetNumAnims: Integer;
    /// <summary>
    /// True after MakeDefault was called; CopyFrom does not clear it.
    /// </summary>
    function GetDefaulted: Boolean;
    /// <summary>
    /// Name of the md5 model, or the empty string when no model is set.
    /// </summary>
    function GetModelName: AnsiString;
    /// <summary>
    /// The anim with the one based number AIndex; nil for 0, for negative numbers and for numbers
    /// above the anim count.
    /// </summary>
    function GetAnimByIndex(const AIndex: Integer): IAnim;
    /// <summary>
    /// Linear search for an anim whose suffix-free Name equals AName exactly (case sensitive).
    /// </summary>
    function HasAnim(const AName: AnsiString): Boolean;
    /// <summary>
    /// One based number of the first anim whose FullName equals AName exactly; 0 when none does.
    /// </summary>
    function GetSpecificAnim(const AName: AnsiString): Integer;
    /// <summary>
    /// Resolves an anim name to its one based number. A name ending in a digit is looked up as a
    /// full name. Otherwise the anims called AName (at most 64 are collected) are candidates and
    /// ARandom(count) picks one. Returns 0 when nothing matches; ARandom must be assigned whenever
    /// a plain name can match.
    /// </summary>
    function GetAnim(const AName: AnsiString; const ARandom: TAnimRandomInt): Integer;
    /// <summary>
    /// Index of the joint named AName, compared ignoring case; -1 when there is no model or no match.
    /// </summary>
    function FindJoint(const AName: AnsiString): Integer;
    /// <summary>
    /// The name of joint AHandle from the md5 model; the empty string when there is no model.
    /// </summary>
    /// <exception cref="EAnimException">There is a model and AHandle is out of range.</exception>
    function GetJointName(const AHandle: Integer): AnsiString;
    /// <summary>
    /// Parses a space separated list of joint names into joint indexes without duplicates. A leading
    /// '-' removes the joint, a '*' (after the optional '-') also takes the children that follow it
    /// in the table. Unknown names are reported to ALog (if assigned) and skipped. Returns nil
    /// when the definition has no model.
    /// </summary>
    function GetJointList(const AJointNames: AnsiString; const ALog: IIdLibLog): TArray<Integer>;
    /// <summary>
    /// Length of the joint list of AChannel.
    /// </summary>
    /// <exception cref="EAnimException">AChannel is outside 0..ANIM_NUM_ANIM_CHANNELS - 1.</exception>
    function NumJointsOnChannel(const AChannel: Integer): Integer;
    /// <summary>
    /// The stored joint list of AChannel (not a copy); a channel never set is an empty array.
    /// </summary>
    /// <exception cref="EAnimException">AChannel is outside 0..ANIM_NUM_ANIM_CHANNELS - 1.</exception>
    function GetChannelJoints(const AChannel: Integer): TArray<Integer>;
    /// <summary>
    /// Absolute matrices of the default pose with the visual offset applied to the root: the offset
    /// replaces the root translation when ARemoveOriginOffset, else it is added to it. ABounds is the
    /// model bounds. Without a model the result is nil and ABounds is cleared.
    /// </summary>
    /// <exception cref="EAnimException">The model has no joints.</exception>
    function SetupJoints(const ARemoveOriginOffset: Boolean; out ABounds: TGeoBounds): TArray<TMd5JointMat>;
    /// <summary>
    /// Same as GetModel: nil until SetModel or CopyFrom supplied one and after MakeDefault.
    /// </summary>
    property Model: IMd5Model read GetModel;
    /// <summary>
    /// Same as GetJointInfo: the joint record at AHandle, EAnimException when out of range.
    /// </summary>
    property JointInfo[const AHandle: Integer]: TAnimJointInfo read GetJointInfo;
  end;

implementation

uses
  DelphiDoom.Models.Md5.Types;

const
  MAX_ANIMS = 64;

function IsSpaceChar(const AChar: AnsiChar): Boolean;
begin
  Result := AChar in [#9, #10, #11, #12, #13, ' '];
end;

{ TModelDef }

constructor TModelDef.Create(const AName: AnsiString);
begin
  inherited Create;
  FName := AName;
  FAnims := TList<IAnim>.Create;
end;

destructor TModelDef.Destroy;
begin
  FAnims.Free;
  inherited Destroy;
end;

procedure TModelDef.Clear;
var
  LChannel: Integer;
begin
  FAnims.Clear;
  FJoints := nil;
  FJointParents := nil;
  FModel := nil;
  FSkinName := '';
  FOffset.Zero;
  for LChannel := 0 to ANIM_NUM_ANIM_CHANNELS - 1 do
    FChannelJoints[LChannel] := nil;
end;

procedure TModelDef.MakeDefault;
begin
  Clear;
  FDefaulted := True;
end;

procedure TModelDef.CopyFrom(const AOther: IModelDef);
var
  LIndex, LChannel: Integer;
begin
  Clear;
  FOffset := AOther.Offset;
  FModel := AOther.Model;
  FSkinName := AOther.SkinName;
  for LIndex := 1 to AOther.NumAnims - 1 do
    FAnims.Add(AOther.GetAnimByIndex(LIndex).Clone);
  SetLength(FJoints, AOther.NumJoints);
  for LIndex := 0 to High(FJoints) do
    FJoints[LIndex] := AOther.JointInfo[LIndex];
  FJointParents := Copy(AOther.JointParents);
  for LChannel := 0 to ANIM_NUM_ANIM_CHANNELS - 1 do
    FChannelJoints[LChannel] := Copy(AOther.GetChannelJoints(LChannel));
end;

procedure TModelDef.SetModel(const AModel: IMd5Model);
var
  LIndex, LNumJoints: Integer;
begin
  FModel := AModel;
  LNumJoints := AModel.NumJoints;
  SetLength(FJoints, LNumJoints);
  SetLength(FJointParents, LNumJoints);
  SetLength(FChannelJoints[ANIMCHANNEL_ALL], LNumJoints);
  for LIndex := 0 to LNumJoints - 1 do
  begin
    FJoints[LIndex].Channel := ANIMCHANNEL_ALL;
    FJoints[LIndex].Num := LIndex;
    FJoints[LIndex].ParentNum := AModel.Joints[LIndex].Parent;
    FJointParents[LIndex] := FJoints[LIndex].ParentNum;
    FChannelJoints[ANIMCHANNEL_ALL][LIndex] := LIndex;
  end;
end;

procedure TModelDef.SetSkinName(const AValue: AnsiString);
begin
  FSkinName := AValue;
end;

procedure TModelDef.SetOffset(const AValue: TIdVec3);
begin
  FOffset := AValue;
end;

function TModelDef.AnimCount: Integer;
begin
  Result := FAnims.Count;
end;

function TModelDef.GetAnimAt(const AIndex: Integer): IAnim;
begin
  Result := FAnims[AIndex];
end;

procedure TModelDef.AddAnim(const AAnim: IAnim);
begin
  FAnims.Add(AAnim);
end;

procedure TModelDef.ReplaceAnim(const AIndex: Integer; const AAnim: IAnim);
begin
  FAnims[AIndex] := AAnim;
end;

procedure TModelDef.RemoveAnimAt(const AIndex: Integer);
begin
  FAnims.Delete(AIndex);
end;

procedure TModelDef.SetJointChannel(const AJoint, AChannel: Integer);
begin
  FJoints[AJoint].Channel := AChannel;
end;

procedure TModelDef.SetChannelJoints(const AChannel: Integer; const AJoints: TArray<Integer>);
begin
  CheckChannel(AChannel);
  FChannelJoints[AChannel] := AJoints;
end;

procedure TModelDef.CheckChannel(const AChannel: Integer);
begin
  if (AChannel < 0) or (AChannel >= ANIM_NUM_ANIM_CHANNELS) then
    raise EAnimException.CreateFmt(SAnimChannelRange, [AChannel]);
end;

function TModelDef.GetName: AnsiString;
begin
  Result := FName;
end;

function TModelDef.GetModel: IMd5Model;
begin
  Result := FModel;
end;

function TModelDef.GetSkinName: AnsiString;
begin
  Result := FSkinName;
end;

function TModelDef.GetOffset: TIdVec3;
begin
  Result := FOffset;
end;

function TModelDef.GetNumJoints: Integer;
begin
  Result := Length(FJoints);
end;

function TModelDef.GetJointInfo(const AHandle: Integer): TAnimJointInfo;
begin
  if (AHandle < 0) or (AHandle >= Length(FJoints)) then
    raise EAnimException.CreateFmt(SAnimJointHandle, [AHandle, Length(FJoints)]);
  Result := FJoints[AHandle];
end;

function TModelDef.GetJointParents: TArray<Integer>;
begin
  Result := FJointParents;
end;

function TModelDef.GetNumAnims: Integer;
begin
  Result := FAnims.Count + 1;
end;

function TModelDef.GetDefaulted: Boolean;
begin
  Result := FDefaulted;
end;

function TModelDef.GetModelName: AnsiString;
begin
  if Assigned(FModel) then
    Result := FModel.Name
  else
    Result := '';
end;

function TModelDef.GetAnimByIndex(const AIndex: Integer): IAnim;
begin
  if (AIndex < 1) or (AIndex > FAnims.Count) then
    Result := nil
  else
    Result := FAnims[AIndex - 1];
end;

function TModelDef.HasAnim(const AName: AnsiString): Boolean;
var
  LAnim: IAnim;
begin
  for LAnim in FAnims do
    if LAnim.Name = AName then
      Exit(True);
  Result := False;
end;

function TModelDef.GetSpecificAnim(const AName: AnsiString): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FAnims.Count - 1 do
    if FAnims[LIndex].FullName = AName then
      Exit(LIndex + 1);
  Result := 0;
end;

function TModelDef.GetAnim(const AName: AnsiString; const ARandom: TAnimRandomInt): Integer;
var
  LIndex, LCount: Integer;
  LList: array[0..MAX_ANIMS - 1] of Integer;
begin
  if (Length(AName) > 0) and (AName[Length(AName)] in ['0'..'9']) then
    Exit(GetSpecificAnim(AName));
  LCount := 0;
  for LIndex := 0 to FAnims.Count - 1 do
    if FAnims[LIndex].Name = AName then
    begin
      LList[LCount] := LIndex;
      Inc(LCount);
      if LCount >= MAX_ANIMS then
        Break;
    end;
  if LCount = 0 then
    Exit(0);
  Result := LList[ARandom(LCount)] + 1;
end;

function TModelDef.FindJoint(const AName: AnsiString): Integer;
var
  LIndex: Integer;
begin
  Result := -1;
  if not Assigned(FModel) then
    Exit;
  for LIndex := 0 to Length(FJoints) - 1 do
    if SameText(string(FModel.Joints[LIndex].Name), string(AName)) then
      Exit(LIndex);
end;

function TModelDef.GetJointName(const AHandle: Integer): AnsiString;
begin
  Result := '';
  if not Assigned(FModel) then
    Exit;
  if (AHandle < 0) or (AHandle >= Length(FJoints)) then
    raise EAnimException.CreateFmt(SAnimJointHandle, [AHandle, Length(FJoints)]);
  Result := FModel.Joints[AHandle].Name;
end;

function TModelDef.GetJointList(const AJointNames: AnsiString; const ALog: IIdLibLog): TArray<Integer>;
var
  LList: TList<Integer>;
  LPos, LJoint, LChild, LIndex: Integer;
  LName: AnsiString;
  LGetChildren, LSubtract: Boolean;

  procedure Apply(const AHandle: Integer);
  begin
    if not LSubtract then
    begin
      if LList.IndexOf(AHandle) < 0 then
        LList.Add(AHandle);
    end
    else
      LList.Remove(AHandle);
  end;

begin
  Result := nil;
  if not Assigned(FModel) then
    Exit;
  LList := TList<Integer>.Create;
  try
    LPos := 1;
    while LPos <= Length(AJointNames) do
    begin
      while (LPos <= Length(AJointNames)) and IsSpaceChar(AJointNames[LPos]) do
        Inc(LPos);
      if LPos > Length(AJointNames) then
        Break;
      LName := '';
      LSubtract := AJointNames[LPos] = '-';
      if LSubtract then
        Inc(LPos);
      LGetChildren := (LPos <= Length(AJointNames)) and (AJointNames[LPos] = '*');
      if LGetChildren then
        Inc(LPos);
      while (LPos <= Length(AJointNames)) and not IsSpaceChar(AJointNames[LPos]) do
      begin
        LName := LName + AJointNames[LPos];
        Inc(LPos);
      end;
      LJoint := FindJoint(LName);
      if LJoint < 0 then
      begin
        if Assigned(ALog) then
          ALog.Warning(Format('Unknown joint ''%s'' in ''%s'' for model ''%s''',
            [string(LName), string(AJointNames), string(FName)]));
        Continue;
      end;
      Apply(LJoint);
      if LGetChildren then
        for LIndex := LJoint + 1 to FModel.NumJoints - 1 do
        begin
          LChild := LIndex;
          // all children of the joint follow it in the list: stop at the first that is not one
          if FJoints[LChild].ParentNum < LJoint then
            Break;
          Apply(FJoints[LChild].Num);
        end;
    end;
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

function TModelDef.NumJointsOnChannel(const AChannel: Integer): Integer;
begin
  CheckChannel(AChannel);
  Result := Length(FChannelJoints[AChannel]);
end;

function TModelDef.GetChannelJoints(const AChannel: Integer): TArray<Integer>;
begin
  CheckChannel(AChannel);
  Result := FChannelJoints[AChannel];
end;

function TModelDef.SetupJoints(const ARemoveOriginOffset: Boolean; out ABounds: TGeoBounds): TArray<TMd5JointMat>;
var
  LNumJoints: Integer;
  LPose: TArray<TMd5JointQuat>;
begin
  Result := nil;
  ABounds := TGeoBounds.Cleared;
  if not Assigned(FModel) then
    Exit;
  LNumJoints := FModel.NumJoints;
  if LNumJoints = 0 then
    raise EAnimException.CreateFmt(SAnimNoJoints, [string(FModel.Name)]);
  LPose := FModel.DefaultPose;
  Result := FModel.Skeleton.ConvertToMatrices(LPose);
  // check if we offset the model by the origin joint
  if ARemoveOriginOffset then
    Result[0].SetTranslation(FOffset)
  else
    Result[0].SetTranslation(LPose[0].T + FOffset);
  FModel.Skeleton.TransformJoints(Result, 1, Length(FJoints) - 1);
  ABounds := FModel.Bounds;
end;

end.
