{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the beams and the second model of the BFG }
{                                                                              }
{  Port of Doom 3 (id Software): game\Projectile.h, Projectile.cpp (the        }
{  beamTarget_t of idBFGProjectile, its render entities on the "_beam" model,  }
{  the secondModel, FreeBeams and their part of Save and Restore).             }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Projectile.BfgBeams;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>beamTarget_t: the target, the render entity of its beam, the handle of the definition (-1 none)</summary>
  TD3BfgBeam = record
    Target: TD3EntityPtr;
    Parms: TD3RenderEntityParms;
    Handle: Integer;
  end;

  /// <summary>
  ///   The drawing of the BFG: one render entity on the <c>_beam</c> model for every target (from the projectile to
  ///   the centre of the target, with the skin <c>skin_beam</c>) and the second model (<c>model_two</c>) that follows
  ///   the projectile. The definitions are added to the render world given (none without one, or when the world has
  ///   no model of the name: the parameters are kept all the same)
  /// </summary>
  // stile-ok: S05 il record dei raggi della sola classe (beamTarget_t)
  TD3BfgBeams = class
  strict private
    FRenderWorld: ID3RenderWorld;
    FBeams: TList<TD3BfgBeam>;
    FSecondModel: TD3RenderEntityParms;
    FSecondModelName: AnsiString;
    FSecondHandle: Integer;
    function FindModel(const AName: AnsiString): ID3RenderModel;
    function AddDef(const AParms: TD3RenderEntityParms): Integer;
    procedure UpdateDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    procedure FreeDef(var AHandle: Integer);
    procedure SaveParms(const ASave: ID3SaveGame; const AParms: TD3RenderEntityParms);
    function RestoreParms(const ARestore: ID3RestoreGame): TD3RenderEntityParms;
    function GetBeam(const AIndex: Integer): TD3BfgBeam;
  public
    /// <summary>The beams of a projectile on the render world of the game (nil: nothing is drawn)</summary>
    constructor Create(const ARenderWorld: ID3RenderWorld);
    /// <summary>~idBFGProjectile: FreeBeams and the second model</summary>
    destructor Destroy; override;
    /// <summary>beamTargets.Clear (the definitions of the beams are freed first)</summary>
    procedure Clear;
    /// <summary>
    ///   The second model of the spawn and of the launch: <c>model_two</c> with white parameters, no shadow; added to
    ///   the world when <c>AAdd</c> (the launch) at the origin and axis given
    /// </summary>
    procedure SetupSecondModel(const AName: AnsiString; const AAdd: Boolean; const AOrigin: TIdVec3;
      const AAxis: TIdMat3);
    /// <summary>
    ///   A beam to a target of the launch: at the origin and axis of the projectile, with the width, white, the
    ///   diversity, the model <c>_beam</c> and the skin; added to the world
    /// </summary>
    procedure AddBeam(const ATarget: TD3EntityPtr; const AOrigin: TIdVec3; const AAxis: TIdMat3;
      const AWidth, ADiversity: Single; const ASkin: AnsiString);
    /// <summary>
    ///   The update of a beam in the think: from the projectile to the end point, with the colour and alpha
    ///   <c>AColor</c>; its definition is updated when <c>APresent</c>
    /// </summary>
    procedure SetBeam(const AIndex: Integer; const AOrigin, AEnd: TIdVec3; const AColor: Single);
    /// <summary>gameRenderWorld-&gt;UpdateEntityDef of the beam (nothing without a definition)</summary>
    procedure PresentBeam(const AIndex: Integer);
    /// <summary>SHADERPARM_BEAM_WIDTH of a beam (the explosion: the definition is not updated, as in the C++)</summary>
    procedure SetBeamWidth(const AIndex: Integer; const AWidth: Single);
    /// <summary>The second model follows the projectile (its definition updated when it has one)</summary>
    procedure MoveSecondModel(const AOrigin: TIdVec3);
    /// <summary>secondModel.axis (used at the next update)</summary>
    procedure SetSecondModelAxis(const AAxis: TIdMat3);
    /// <summary>The definition of the second model is freed (the explosion)</summary>
    procedure FreeSecondModel;
    /// <summary>FreeBeams: the definitions of the beams are freed, the targets stay</summary>
    procedure FreeBeams;
    /// <summary>
    ///   The part of idBFGProjectile::Save: the number of beams, each with its target, its render entity and whether
    ///   it had a definition; the second model and whether it had one
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c>: a beam or second model that had a definition gets a new one</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>The number of beams</summary>
    function Count: Integer;
    /// <summary>A beam</summary>
    property Beams[const AIndex: Integer]: TD3BfgBeam read GetBeam; default;
    /// <summary>The render entity of the second model</summary>
    property SecondModel: TD3RenderEntityParms read FSecondModel;
    /// <summary>The handle of the definition of the second model (-1 none)</summary>
    property SecondHandle: Integer read FSecondHandle;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Scenes.Intf, DelphiDoom.D3Game.Types;

const
  // renderModelManager->FindModel( "_beam" )
  SBeamModel: AnsiString = '_beam';
  SBadBeams = 'idBFGProjectile::Restore: invalid number of beam targets (%d)';
  SHADERPARM_RED = 0;
  SHADERPARM_GREEN = 1;
  SHADERPARM_BLUE = 2;
  SHADERPARM_ALPHA = 3;
  SHADERPARM_DIVERSITY = 5;
  SHADERPARM_BEAM_END_X = 8;
  SHADERPARM_BEAM_END_Y = 9;
  SHADERPARM_BEAM_END_Z = 10;
  SHADERPARM_BEAM_WIDTH = 11;
  WHITE: Single = 1.0;

constructor TD3BfgBeams.Create(const ARenderWorld: ID3RenderWorld);
begin
  inherited Create;
  FRenderWorld := ARenderWorld;
  FBeams := TList<TD3BfgBeam>.Create;
  FSecondHandle := -1;
end;

destructor TD3BfgBeams.Destroy;
begin
  if Assigned(FBeams) then
    FreeBeams;
  FreeSecondModel;
  FBeams.Free;
  inherited Destroy;
end;

function TD3BfgBeams.GetBeam(const AIndex: Integer): TD3BfgBeam;
begin
  Result := FBeams[AIndex];
end;

function TD3BfgBeams.Count: Integer;
begin
  Result := FBeams.Count;
end;

function TD3BfgBeams.FindModel(const AName: AnsiString): ID3RenderModel;
var
  LScenes: ID3RenderScenes;
begin
  Result := nil;
  if (AName <> '') and Supports(FRenderWorld, ID3RenderScenes, LScenes) then
    Result := LScenes.FindProcModel(AName);
end;

function TD3BfgBeams.AddDef(const AParms: TD3RenderEntityParms): Integer;
begin
  // the original always has a model (the default one): here a name with none adds nothing to draw
  Result := -1;
  if Assigned(FRenderWorld) and Assigned(AParms.Model) then
    Result := FRenderWorld.Defs.AddEntityDef(AParms);
end;

procedure TD3BfgBeams.UpdateDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
begin
  if (AHandle >= 0) and Assigned(FRenderWorld) then
    FRenderWorld.Defs.UpdateEntityDef(AHandle, AParms);
end;

procedure TD3BfgBeams.FreeDef(var AHandle: Integer);
begin
  if (AHandle >= 0) and Assigned(FRenderWorld) then
    FRenderWorld.Defs.FreeEntityDef(AHandle);
  AHandle := -1;
end;

procedure TD3BfgBeams.Clear;
begin
  FreeBeams;
  FBeams.Clear;
end;

procedure TD3BfgBeams.SetupSecondModel(const AName: AnsiString; const AAdd: Boolean; const AOrigin: TIdVec3;
  const AAxis: TIdMat3);
begin
  // memset( &secondModel, 0 ): a definition still there is lost in the original; here it is freed
  FreeSecondModel;
  FSecondModel := Default(TD3RenderEntityParms);
  FSecondModel.Axis := TIdMat3.Identity;
  FSecondModelName := AName;
  if AName = '' then
    Exit;
  FSecondModel.Model := FindModel(AName);
  if Assigned(FSecondModel.Model) then
    FSecondModel.Bounds := FSecondModel.Model.Bounds;
  FSecondModel.ShaderParms[SHADERPARM_RED] := WHITE;
  FSecondModel.ShaderParms[SHADERPARM_GREEN] := WHITE;
  FSecondModel.ShaderParms[SHADERPARM_BLUE] := WHITE;
  FSecondModel.ShaderParms[SHADERPARM_ALPHA] := WHITE;
  // noSelfShadow is not in the parameters of the render world
  FSecondModel.NoShadow := True;
  if AAdd then
  begin
    FSecondModel.Origin := AOrigin;
    FSecondModel.Axis := AAxis;
    FSecondHandle := AddDef(FSecondModel);
  end;
end;

procedure TD3BfgBeams.AddBeam(const ATarget: TD3EntityPtr; const AOrigin: TIdVec3; const AAxis: TIdMat3;
  const AWidth, ADiversity: Single; const ASkin: AnsiString);
var
  LBeam: TD3BfgBeam;
begin
  LBeam.Target := ATarget;
  LBeam.Parms := Default(TD3RenderEntityParms);
  LBeam.Parms.Origin := AOrigin;
  LBeam.Parms.Axis := AAxis;
  LBeam.Parms.ShaderParms[SHADERPARM_BEAM_WIDTH] := AWidth;
  LBeam.Parms.ShaderParms[SHADERPARM_RED] := WHITE;
  LBeam.Parms.ShaderParms[SHADERPARM_GREEN] := WHITE;
  LBeam.Parms.ShaderParms[SHADERPARM_BLUE] := WHITE;
  LBeam.Parms.ShaderParms[SHADERPARM_ALPHA] := WHITE;
  LBeam.Parms.ShaderParms[SHADERPARM_DIVERSITY] := ADiversity;
  LBeam.Parms.Model := FindModel(SBeamModel);
  LBeam.Parms.Bounds.Clear;
  // declManager->FindSkin( skin ): the name of the skin ('' none)
  LBeam.Parms.CustomSkin := ASkin;
  LBeam.Handle := AddDef(LBeam.Parms);
  FBeams.Add(LBeam);
end;

procedure TD3BfgBeams.SetBeam(const AIndex: Integer; const AOrigin, AEnd: TIdVec3; const AColor: Single);
var
  LBeam: TD3BfgBeam;
begin
  LBeam := FBeams[AIndex];
  LBeam.Parms.Origin := AOrigin;
  LBeam.Parms.ShaderParms[SHADERPARM_BEAM_END_X] := AEnd.X;
  LBeam.Parms.ShaderParms[SHADERPARM_BEAM_END_Y] := AEnd.Y;
  LBeam.Parms.ShaderParms[SHADERPARM_BEAM_END_Z] := AEnd.Z;
  LBeam.Parms.ShaderParms[SHADERPARM_RED] := AColor;
  LBeam.Parms.ShaderParms[SHADERPARM_GREEN] := AColor;
  LBeam.Parms.ShaderParms[SHADERPARM_BLUE] := AColor;
  LBeam.Parms.ShaderParms[SHADERPARM_ALPHA] := AColor;
  FBeams[AIndex] := LBeam;
end;

procedure TD3BfgBeams.PresentBeam(const AIndex: Integer);
begin
  UpdateDef(FBeams[AIndex].Handle, FBeams[AIndex].Parms);
end;

procedure TD3BfgBeams.SetBeamWidth(const AIndex: Integer; const AWidth: Single);
var
  LBeam: TD3BfgBeam;
begin
  LBeam := FBeams[AIndex];
  LBeam.Parms.ShaderParms[SHADERPARM_BEAM_WIDTH] := AWidth;
  FBeams[AIndex] := LBeam;
end;

procedure TD3BfgBeams.MoveSecondModel(const AOrigin: TIdVec3);
begin
  if FSecondHandle < 0 then
    Exit;
  FSecondModel.Origin := AOrigin;
  UpdateDef(FSecondHandle, FSecondModel);
end;

procedure TD3BfgBeams.SetSecondModelAxis(const AAxis: TIdMat3);
begin
  FSecondModel.Axis := AAxis;
end;

procedure TD3BfgBeams.FreeSecondModel;
begin
  FreeDef(FSecondHandle);
end;

procedure TD3BfgBeams.FreeBeams;
var
  LIndex: Integer;
  LBeam: TD3BfgBeam;
begin
  for LIndex := 0 to FBeams.Count - 1 do
  begin
    LBeam := FBeams[LIndex];
    if LBeam.Handle >= 0 then
    begin
      FreeDef(LBeam.Handle);
      FBeams[LIndex] := LBeam;
    end;
  end;
end;

procedure TD3BfgBeams.SaveParms(const ASave: ID3SaveGame; const AParms: TD3RenderEntityParms);
var
  LParm: Integer;
begin
  // WriteRenderEntity: what the drawing of the BFG sets (the model and the skin by name)
  if Assigned(AParms.Model) then
    ASave.WriteString(AParms.Model.Name)
  else
    ASave.WriteString('');
  ASave.WriteString(AParms.CustomSkin);
  ASave.WriteVec3(AParms.Bounds.Mins);
  ASave.WriteVec3(AParms.Bounds.Maxs);
  ASave.WriteVec3(AParms.Origin);
  ASave.WriteMat3(AParms.Axis);
  for LParm := Low(AParms.ShaderParms) to High(AParms.ShaderParms) do
    ASave.WriteFloat(AParms.ShaderParms[LParm]);
  ASave.WriteBool(AParms.NoShadow);
end;

function TD3BfgBeams.RestoreParms(const ARestore: ID3RestoreGame): TD3RenderEntityParms;
var
  LParm: Integer;
begin
  Result := Default(TD3RenderEntityParms);
  Result.Model := FindModel(ARestore.ReadString);
  Result.CustomSkin := ARestore.ReadString;
  Result.Bounds.Mins := ARestore.ReadVec3;
  Result.Bounds.Maxs := ARestore.ReadVec3;
  Result.Origin := ARestore.ReadVec3;
  Result.Axis := ARestore.ReadMat3;
  for LParm := Low(Result.ShaderParms) to High(Result.ShaderParms) do
    Result.ShaderParms[LParm] := ARestore.ReadFloat;
  Result.NoShadow := ARestore.ReadBool;
end;

procedure TD3BfgBeams.SaveTo(const ASave: ID3SaveGame);
var
  LBeam: TD3BfgBeam;
begin
  ASave.WriteInt(FBeams.Count);
  for LBeam in FBeams do
  begin
    ASave.WriteInt(LBeam.Target.Value);
    SaveParms(ASave, LBeam.Parms);
    ASave.WriteBool(LBeam.Handle >= 0);
  end;
  ASave.WriteString(FSecondModelName);
  SaveParms(ASave, FSecondModel);
  ASave.WriteBool(FSecondHandle >= 0);
end;

procedure TD3BfgBeams.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LCount, LIndex: Integer;
  LBeam: TD3BfgBeam;
begin
  Clear;
  FreeSecondModel;
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > D3_MAX_GENTITIES) then
    ARestore.Error(AnsiString(Format(SBadBeams, [LCount])));
  for LIndex := 0 to LCount - 1 do
  begin
    LBeam.Target := TD3EntityPtr.FromValue(ARestore.ReadInt);
    LBeam.Parms := RestoreParms(ARestore);
    LBeam.Handle := -1;
    if ARestore.ReadBool then
      LBeam.Handle := AddDef(LBeam.Parms);
    FBeams.Add(LBeam);
  end;
  FSecondModelName := ARestore.ReadString;
  FSecondModel := RestoreParms(ARestore);
  if ARestore.ReadBool then
    FSecondHandle := AddDef(FSecondModel);
end;

end.
