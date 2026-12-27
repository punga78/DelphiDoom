{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the console that idCommon prints to,  }
{  given after idCommon                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.EngineConsole;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Lifecycle.Intf;

type
  /// <summary>
  ///   The console of <c>idCommon</c> and of the life cycle before the console exists: the printer of
  ///   <c>idCommon</c> is made first and the console needs it. Until <c>Attach</c> (and after <c>Detach</c>) the
  ///   text printed is lost and the calls of the life cycle do nothing.
  /// </summary>
  TD3EngineConsole = class(TInterfacedObject, ID3CommonConsole, ID3ConsoleControl)
  strict private
    FPrint: ID3CommonConsole;
    FControl: ID3ConsoleControl;
  public
    /// <summary>The console that takes the calls from now on</summary>
    procedure Attach(const APrint: ID3CommonConsole; const AControl: ID3ConsoleControl);
    /// <summary>No console any more (before it dies)</summary>
    procedure Detach;
    { ID3CommonConsole }
    /// <summary>To the console, if any</summary>
    procedure Print(const AText: AnsiString);
    { ID3ConsoleControl }
    /// <summary>To the console, if any</summary>
    procedure Init;
    /// <summary>To the console, if any</summary>
    procedure Shutdown;
    /// <summary>To the console, if any</summary>
    procedure ClearNotifyLines;
  end;

implementation

procedure TD3EngineConsole.Attach(const APrint: ID3CommonConsole; const AControl: ID3ConsoleControl);
begin
  FPrint := APrint;
  FControl := AControl;
end;

procedure TD3EngineConsole.Detach;
begin
  FPrint := nil;
  FControl := nil;
end;

procedure TD3EngineConsole.Print(const AText: AnsiString);
begin
  if Assigned(FPrint) then
    FPrint.Print(AText);
end;

procedure TD3EngineConsole.Init;
begin
  if Assigned(FControl) then
    FControl.Init;
end;

procedure TD3EngineConsole.Shutdown;
begin
  if Assigned(FControl) then
    FControl.Shutdown;
end;

procedure TD3EngineConsole.ClearNotifyLines;
begin
  if Assigned(FControl) then
    FControl.ClearNotifyLines;
end;

end.
