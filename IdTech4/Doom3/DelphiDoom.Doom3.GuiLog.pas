{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - what the guis print                   }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GuiLog;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Classes, DelphiDoom.IdLib.Core.Intf;

type
  /// <summary>
  ///   The log of the guis of the program: the warnings are kept (distinct, in order) and counted, the messages are
  ///   counted. The guis do not write to the log of the engine, so the warnings line of the summary does not change
  ///   with them: the program prints them on a line of their own
  /// </summary>
  TD3GuiLog = class(TInterfacedObject, IIdLibLog)
  strict private
    FWarnings: TStringList;
    FWarningCount: Integer;
    FMessageCount: Integer;
  public
    /// <summary>No warning yet</summary>
    constructor Create;
    /// <summary>Frees the list of the warnings</summary>
    destructor Destroy; override;
    /// <summary>A message: counted</summary>
    procedure Printf(const AMessage: string);
    /// <summary>A warning: counted, kept if it is new</summary>
    procedure Warning(const AMessage: string);
    /// <summary>The warnings, every distinct text once, in the order they came</summary>
    property Warnings: TStringList read FWarnings;
    /// <summary>The warnings, counted every time</summary>
    property WarningCount: Integer read FWarningCount;
    /// <summary>The messages, counted every time</summary>
    property MessageCount: Integer read FMessageCount;
  end;

implementation

{ TD3GuiLog }

constructor TD3GuiLog.Create;
begin
  inherited Create;
  FWarnings := TStringList.Create;
end;

destructor TD3GuiLog.Destroy;
begin
  FWarnings.Free;
  inherited Destroy;
end;

procedure TD3GuiLog.Printf(const AMessage: string);
begin
  Inc(FMessageCount);
end;

procedure TD3GuiLog.Warning(const AMessage: string);
begin
  Inc(FWarningCount);
  if FWarnings.IndexOf(AMessage) < 0 then
    FWarnings.Add(AMessage);
end;

end.
