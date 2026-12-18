{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the warnings of the libraries on the        }
{  console                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.ConsoleLogSink;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Logging.Types, DelphiDoom.Logging.Intf,
  DelphiDoom.Logging.LogSink.Intf, DelphiDoom.Q3Host.Intf;

type
  /// <summary>
  ///   The sink of an ILog over the console of the program: only the channel of the standard output is written (a
  ///   warning goes to the error file too, and an error also to a dialog: this program has neither, and writing every
  ///   channel would print a message more than once). Every message ends with one line feed
  /// </summary>
  TQ3ConsoleLogSink = class(TInterfacedObject, ILogSink)
  strict private
    FConsole: IQ3HostConsole;
  public
    /// <summary>EArgumentNilException without a console</summary>
    constructor Create(const AConsole: IQ3HostConsole);
    /// <inheritdoc/>
    procedure Write(AChannel: TLogChannel; const AText: string);
  end;

implementation

{ TQ3ConsoleLogSink }

constructor TQ3ConsoleLogSink.Create(const AConsole: IQ3HostConsole);
begin
  inherited Create;
  if not Assigned(AConsole) then
    raise EArgumentNilException.Create('AConsole');
  FConsole := AConsole;
end;

procedure TQ3ConsoleLogSink.Write(AChannel: TLogChannel; const AText: string);
begin
  if AChannel = TLogChannel.Output then
    FConsole.Print(AnsiString(TrimRight(AText) + #10));
end;

end.
