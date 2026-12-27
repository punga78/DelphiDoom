{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the file of recorded events of -events         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.EventsFile;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Wad.Fs.Intf, DelphiDoom.D3Host.RecordedInput;

type
  /// <summary>
  ///   The option <c>-events &lt;file&gt;</c> of Doom3 -headless, -record and -glwindow: the file read from the disk of
  ///   the environment as the source of the recorded events (TD3InputEventFile)
  /// </summary>
  TD3EventsFile = class
  public
    /// <summary>
    ///   The source of the events of the file; ED3HostException if the file cannot be read or a line is wrong. The
    ///   caller gives it to the engine as an interface, which keeps it alive
    /// </summary>
    class function Load(const ADisk: IGameDisk; const AFileName: string): TD3RecordedInput; static;
  end;

implementation

uses
  System.Classes, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.InputEventFile;

const
  SNoEventsFile = 'cannot read the events file %s';

class function TD3EventsFile.Load(const ADisk: IGameDisk; const AFileName: string): TD3RecordedInput;
var
  LStream: TStream;
  LText: AnsiString;
begin
  LStream := ADisk.OpenRead(AFileName);
  if not Assigned(LStream) then
    raise ED3HostException.CreateFmt(SNoEventsFile, [AFileName]);
  try
    SetLength(LText, LStream.Size);
    if Length(LText) > 0 then
      LStream.ReadBuffer(LText[1], Length(LText));
  finally
    LStream.Free;
  end;
  Result := TD3RecordedInput.Create(TD3InputEventFile.Parse(LText));
end;

end.
