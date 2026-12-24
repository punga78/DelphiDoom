{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scripted clip of the     }
{  sweeps of an articulated figure                                             }
{                                                                              }
{  The fake idClip of Tools\Verifica\255\harness_pushbody.cpp written in       }
{  Delphi: every sweep writes a SWEEP line with its arguments and answers the  }
{  next scripted result.                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FigureSweepFake;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Push.Intf, DelphiDoom.D3Game.AF.PushSweep.Intf;

type
  /// <summary>
  ///   The clip of the sweeps of the figure in the harness: every query writes its arguments and answers the next
  ///   scripted result (fraction 1, entity 4095, id 0 when there is none)
  /// </summary>
  TD3ScriptedFigureSweep = class(TInterfacedObject, ID3AFPushSweep)
  strict private
    type
      TAnswer = record
        Fraction: Single;
        EntityNum: Integer;
        Id: Integer;
      end;
    var
      FOut: TStrings;
      FAnswers: TList<TAnswer>;
      FSelf: TObject;
    function PassText(const APass: TObject): string;
    procedure Answer(var AResults: TCollisionTrace; const ALine: string);
  public
    /// <summary>The lines go to <c>AOut</c> (not owned); <c>ASelf</c> is the pass entity written as "self"</summary>
    constructor Create(const AOut: TStrings; const ASelf: TObject);
    destructor Destroy; override;
    /// <summary>What a later sweep answers (the command <c>sweep</c>)</summary>
    procedure AddAnswer(const AFraction: Single; const AEntityNum, AId: Integer);
    /// <summary>SWEEP T</summary>
    procedure Translation(var AResults: TCollisionTrace; const AStart, AEnd: TIdVec3; const AModel: TD3ClipModel;
      const AAxis: TIdMat3; const AContentMask: Integer; const APass: TObject);
    /// <summary>SWEEP TM</summary>
    procedure TranslationModel(var AResults: TCollisionTrace; const AStart, AEnd: TIdVec3; const AModel: TD3ClipModel;
      const AAxis: TIdMat3; const AContentMask: Integer; const AOther: ID3PushClipModel);
    /// <summary>SWEEP R</summary>
    procedure Rotation(var AResults: TCollisionTrace; const AStart: TIdVec3; const ARotation: TIdRotation;
      const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer; const APass: TObject);
    /// <summary>SWEEP RM</summary>
    procedure RotationModel(var AResults: TCollisionTrace; const AStart: TIdVec3; const ARotation: TIdRotation;
      const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer; const AOther: ID3PushClipModel);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.ClipConvert;

const
  ENTITYNUM_NONE = 4095;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

function VectorBits(const AVector: TIdVec3): string;
begin
  Result := Bits(AVector.X) + Bits(AVector.Y) + Bits(AVector.Z);
end;

function MatrixBits(const AMatrix: TIdMat3): string;
begin
  Result := VectorBits(AMatrix.Rows[0]) + VectorBits(AMatrix.Rows[1]) + VectorBits(AMatrix.Rows[2]);
end;

function RotationBits(const ARotation: TIdRotation): string;
begin
  Result := VectorBits(ARotation.Origin) + VectorBits(ARotation.Vector) + Bits(ARotation.Angle);
end;

constructor TD3ScriptedFigureSweep.Create(const AOut: TStrings; const ASelf: TObject);
begin
  inherited Create;
  FOut := AOut;
  FSelf := ASelf;
  FAnswers := TList<TAnswer>.Create;
end;

destructor TD3ScriptedFigureSweep.Destroy;
begin
  FAnswers.Free;
  inherited Destroy;
end;

procedure TD3ScriptedFigureSweep.AddAnswer(const AFraction: Single; const AEntityNum, AId: Integer);
var
  LAnswer: TAnswer;
begin
  LAnswer.Fraction := AFraction;
  LAnswer.EntityNum := AEntityNum;
  LAnswer.Id := AId;
  FAnswers.Add(LAnswer);
end;

function TD3ScriptedFigureSweep.PassText(const APass: TObject): string;
begin
  if APass = FSelf then
    Result := 'self'
  else if Assigned(APass) then
    Result := 'other'
  else
    Result := 'null';
end;

procedure TD3ScriptedFigureSweep.Answer(var AResults: TCollisionTrace; const ALine: string);
var
  LAnswer: TAnswer;
begin
  LAnswer.Fraction := 1.0;
  LAnswer.EntityNum := ENTITYNUM_NONE;
  LAnswer.Id := 0;
  if FAnswers.Count > 0 then
  begin
    LAnswer := FAnswers[0];
    FAnswers.Delete(0);
  end;
  AResults := Default(TCollisionTrace);
  AResults.Fraction := LAnswer.Fraction;
  AResults.EndAxis := TD3ClipConvert.ToGeo(TIdMat3.Identity);
  AResults.C.EntityNum := LAnswer.EntityNum;
  AResults.C.Id := LAnswer.Id;
  FOut.Add(ALine + ' ->' + Bits(AResults.Fraction) + ' ' + IntToStr(LAnswer.EntityNum) + ' ' + IntToStr(LAnswer.Id));
end;

procedure TD3ScriptedFigureSweep.Translation(var AResults: TCollisionTrace; const AStart, AEnd: TIdVec3;
  const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer; const APass: TObject);
begin
  Answer(AResults, 'SWEEP T' + VectorBits(AStart) + VectorBits(AEnd) + ' ' + IntToStr(AModel.Id) + MatrixBits(AAxis) +
    ' ' + IntToStr(AContentMask) + ' ' + PassText(APass));
end;

procedure TD3ScriptedFigureSweep.TranslationModel(var AResults: TCollisionTrace; const AStart, AEnd: TIdVec3;
  const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer; const AOther: ID3PushClipModel);
begin
  Answer(AResults, 'SWEEP TM' + VectorBits(AStart) + VectorBits(AEnd) + ' ' + IntToStr(AModel.Id) + MatrixBits(AAxis) +
    ' ' + IntToStr(AContentMask) + VectorBits(AOther.GetOrigin) + MatrixBits(AOther.GetAxis));
end;

procedure TD3ScriptedFigureSweep.Rotation(var AResults: TCollisionTrace; const AStart: TIdVec3;
  const ARotation: TIdRotation; const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer;
  const APass: TObject);
begin
  Answer(AResults, 'SWEEP R' + VectorBits(AStart) + RotationBits(ARotation) + ' ' + IntToStr(AModel.Id) +
    MatrixBits(AAxis) + ' ' + IntToStr(AContentMask) + ' ' + PassText(APass));
end;

procedure TD3ScriptedFigureSweep.RotationModel(var AResults: TCollisionTrace; const AStart: TIdVec3;
  const ARotation: TIdRotation; const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer;
  const AOther: ID3PushClipModel);
begin
  Answer(AResults, 'SWEEP RM' + VectorBits(AStart) + RotationBits(ARotation) + ' ' + IntToStr(AModel.Id) +
    MatrixBits(AAxis) + ' ' + IntToStr(AContentMask) + VectorBits(AOther.GetOrigin) + MatrixBits(AOther.GetAxis));
end;

end.
