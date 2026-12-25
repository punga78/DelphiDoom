{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - a sink of the events of the    }
{  window that keeps the keys, by key number                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.KeyEventsFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf;

type
  /// <summary>The keys of the events, in order</summary>
  TQ3RecordingKeySink = class(TInterfacedObject, IGameHostEventSink)
  strict private
    FKeys: string;
  public
    procedure Post(const AEvent: TGameHostEvent);
    /// <summary>"+n" for a key down and "-n" for a key up (n the key number), one per line; then forgets them</summary>
    function TakeKeys: string;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Quake3.Input.KeyNumbers;

{ TQ3RecordingKeySink }

procedure TQ3RecordingKeySink.Post(const AEvent: TGameHostEvent);
begin
  if AEvent.Kind = hekKeyDown then
    FKeys := FKeys + '+' + IntToStr(TQ3KeyNumbers.OfKey(AEvent.VirtualKey, AEvent.ScanCode)) + #10
  else if AEvent.Kind = hekKeyUp then
    FKeys := FKeys + '-' + IntToStr(TQ3KeyNumbers.OfKey(AEvent.VirtualKey, AEvent.ScanCode)) + #10;
end;

function TQ3RecordingKeySink.TakeKeys: string;
begin
  Result := FKeys;
  FKeys := '';
end;

end.
