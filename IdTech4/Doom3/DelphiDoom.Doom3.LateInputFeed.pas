{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - a source of input events given after the      }
{  engine is made                                                              }
{                                                                              }
{  Written for this repository: Doom3 -glwindow makes the engine, runs the     }
{  map command and only then opens the window whose devices are read; as in    }
{  R_InitOpenGL, where Sys_InitInput comes after the window ("input and sound  }
{  systems need to be tied to the new window"). Licensed under the GNU         }
{  General Public License, version 2 or later.                                 }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.LateInputFeed;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.D3Host.InputFeed.Intf;

type
  /// <summary>
  ///   The source of the engine while the window comes and goes: no event before <c>Attach</c> and after
  ///   <c>Detach</c>, the events of the attached source between them. Detach drops the source, so that the
  ///   devices of a window are released before the window is
  /// </summary>
  TD3LateInputFeed = class(TInterfacedObject, ID3InputFeed)
  strict private
    FFeed: ID3InputFeed;
    function GetAttached: Boolean;
  public
    /// <summary>The events come from AFeed from now on; EArgumentNilException if it is nil</summary>
    procedure Attach(const AFeed: ID3InputFeed);
    /// <summary>No event from now on; the source is released</summary>
    procedure Detach;
    /// <summary>The events of the attached source; none without one</summary>
    function Poll(const AFrame: Integer): TArray<TD3InputEvent>;
    /// <summary>True between Attach and Detach</summary>
    property Attached: Boolean read GetAttached;
  end;

implementation

const
  SFeedNil = 'AFeed';

{ TD3LateInputFeed }

procedure TD3LateInputFeed.Attach(const AFeed: ID3InputFeed);
begin
  if not Assigned(AFeed) then
    raise EArgumentNilException.Create(SFeedNil);
  FFeed := AFeed;
end;

procedure TD3LateInputFeed.Detach;
begin
  FFeed := nil;
end;

function TD3LateInputFeed.GetAttached: Boolean;
begin
  Result := Assigned(FFeed);
end;

function TD3LateInputFeed.Poll(const AFrame: Integer): TArray<TD3InputEvent>;
begin
  if Assigned(FFeed) then
    Result := FFeed.Poll(AFrame)
  else
    Result := nil;
end;

end.
