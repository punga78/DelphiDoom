{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - a clock that the program moves                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ManualClock;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, DelphiDoom.Keen.Intf;

type
  /// <summary>
  ///   TimeCount that only changes when the program says so: for the code that draws a still picture or
  ///   plays a recorded demo. A loop that waits for the time (RF_Refresh waits for 2 tics) moves the clock on
  ///   by itself, so it never waits for real
  /// </summary>
  TKeenManualClock = class(TInterfacedObject, IKeenClock)
  strict private
    FTimeCount: Integer;
    FIdleStep: Integer;
  public
    /// <param name="AIdleStep">The tics that the clock moves on each time that the code waits</param>
    /// <summary>Creates the clock; the idle step is the number of counts added by each idle.</summary>
    constructor Create(AIdleStep: Integer = 1);
    /// <summary>Returns the current time counter.</summary>
    function GetTimeCount: Integer;
    /// <summary>Sets the time counter.</summary>
    procedure SetTimeCount(AValue: Integer);
    /// <summary>Advances the time counter by the idle step.</summary>
    procedure Idle;
  end;

implementation

{ TKeenManualClock }

constructor TKeenManualClock.Create(AIdleStep: Integer);
begin
  inherited Create;
  FIdleStep := AIdleStep;
end;

function TKeenManualClock.GetTimeCount: Integer;
begin
  Result := FTimeCount;
end;

procedure TKeenManualClock.SetTimeCount(AValue: Integer);
begin
  FTimeCount := AValue;
end;

procedure TKeenManualClock.Idle;
begin
  Inc(FTimeCount, FIdleStep);
end;

end.
