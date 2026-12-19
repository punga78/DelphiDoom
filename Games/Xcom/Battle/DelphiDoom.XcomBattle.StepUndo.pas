{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - the undo of the last move of a unit  }
{  (issue 210)                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.StepUndo;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomBattle.UnitPose, DelphiDoom.XcomBattle.StepSubject.Intf;

type
  /// <summary>
  ///   Keeps the last move order of the player and takes it back only when nothing observable has happened since
  ///   before it: no tile discovered, nobody seen or seeing, no reaction (no random number drawn), no door, and
  ///   nothing done by the unit after it. The order is: Prepare before the order, Started after it, Settle once the
  ///   battle is at rest, Undo when the player asks
  /// </summary>
  TXcomStepUndo = class
  strict private
    FCandidate: IXcomStepSubject;
    FCandidatePose: TXcomUnitPose;
    FCandidateSeen: TArray<Int64>;
    FSubject: IXcomStepSubject;
    FBefore: TXcomUnitPose;
    FAfter: TXcomUnitPose;
    FSeen: TArray<Int64>;
    FWalking: Boolean;
    class function SameNumbers(const AFirst, ASecond: TArray<Int64>): Boolean; static;
  public
    /// <summary>Remembers the unit and the battle as they are before an order that may move it</summary>
    procedure Prepare(const ASubject: IXcomStepSubject);
    /// <summary>
    ///   After the order: when the unit is walking the prepared state is the one to go back to (the move before it is
    ///   forgotten); otherwise the order moved nothing and the move kept stays
    /// </summary>
    procedure Started(AWalking: Boolean);
    /// <summary>The battle is at rest: the walk is over and this is where it left the unit</summary>
    procedure Settle;
    /// <summary>Takes the last move back; False when there is none or it cannot be taken back</summary>
    function Undo: Boolean;
    /// <summary>Forgets the move kept</summary>
    procedure Clear;
  end;

implementation

const
  SNoSubject = 'ASubject';

procedure TXcomStepUndo.Prepare(const ASubject: IXcomStepSubject);
begin
  if not Assigned(ASubject) then
    raise EArgumentNilException.Create(SNoSubject);
  FCandidate := ASubject;
  FCandidatePose := ASubject.Pose;
  FCandidateSeen := ASubject.Observation;
end;

procedure TXcomStepUndo.Started(AWalking: Boolean);
begin
  if AWalking and Assigned(FCandidate) then
  begin
    FSubject := FCandidate;
    FBefore := FCandidatePose;
    FSeen := FCandidateSeen;
    FWalking := True;
  end;
  FCandidate := nil;
  FCandidateSeen := nil;
end;

procedure TXcomStepUndo.Settle;
begin
  if not FWalking then
    Exit;
  FWalking := False;
  FAfter := FSubject.Pose;
  // a walk that did not move the unit (no time units) leaves nothing to take back
  if FAfter.SameAs(FBefore) then
    Clear;
end;

class function TXcomStepUndo.SameNumbers(const AFirst, ASecond: TArray<Int64>): Boolean;
begin
  Result := (Length(AFirst) = Length(ASecond)) and
    ((Length(AFirst) = 0) or CompareMem(@AFirst[0], @ASecond[0], Length(AFirst) * SizeOf(Int64)));
end;

function TXcomStepUndo.Undo: Boolean;
begin
  Result := Assigned(FSubject) and not FWalking and FSubject.CanRestore and FSubject.Pose.SameAs(FAfter) and
    SameNumbers(FSubject.Observation, FSeen);
  if not Result then
    Exit;
  FSubject.Restore(FBefore);
  Clear;
end;

procedure TXcomStepUndo.Clear;
begin
  FCandidate := nil;
  FCandidateSeen := nil;
  FSubject := nil;
  FSeen := nil;
  FWalking := False;
end;

end.
