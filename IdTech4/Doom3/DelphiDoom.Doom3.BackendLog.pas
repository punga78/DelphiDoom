{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - what the backend prints                        }
{                                                                              }
{  The ILog of the backend in the modes with a renderer: the lines are         }
{  counted and the distinct warnings kept for the summary; with an echo every  }
{  line also goes to the output of the program as it comes (-glwindow: the     }
{  answers of a real driver to the ARB programs). Written for this repository; }
{  licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.BackendLog;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Classes,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Doom3.Types;

type
  /// <summary>
  ///   An ILog that counts: the lines printed, the warnings, the distinct warnings in their order; with an echo every
  ///   line is also written there ("backend: " and the text, "backend warning: " for a warning)
  /// </summary>
  TD3BackendLog = class(TInterfacedObject, ILog)
  strict private
    FLines: Integer;
    FWarnings: Integer;
    FDistinct: TStringList;
    FOrder: TStringList;
    FEcho: TD3OutputProc;
    procedure AddWarning(const AText: string);
    procedure Write(const APrefix, AText: string);
  public
    /// <summary>A log that writes nothing</summary>
    constructor Create; overload;
    /// <summary>A log that also writes every line to AEcho (nil: nothing)</summary>
    constructor Create(const AEcho: TD3OutputProc); overload;
    destructor Destroy; override;
    /// <summary>Counts a line</summary>
    procedure Info(const AText: string);
    /// <summary>Counts a warning and keeps it if it is new</summary>
    procedure Warning(const AText: string);
    /// <summary>As Warning</summary>
    procedure DevWarning(const AText: string);
    /// <summary>As Warning</summary>
    procedure Error(const AText: string);
    /// <summary>The lines of Info</summary>
    property Lines: Integer read FLines;
    /// <summary>The warnings (and errors)</summary>
    property Warnings: Integer read FWarnings;
    /// <summary>The distinct warnings, in the order they first came</summary>
    property Distinct: TStringList read FOrder;
  end;

implementation

const
  SLinePrefix = 'backend: ';
  SWarningPrefix = 'backend warning: ';

{ TD3BackendLog }

constructor TD3BackendLog.Create;
begin
  Create(nil);
end;

constructor TD3BackendLog.Create(const AEcho: TD3OutputProc);
begin
  inherited Create;
  FEcho := AEcho;
  FDistinct := TStringList.Create;
  FDistinct.Sorted := True;
  FDistinct.Duplicates := dupIgnore;
  FDistinct.CaseSensitive := True;
  FOrder := TStringList.Create;
end;

destructor TD3BackendLog.Destroy;
begin
  FOrder.Free;
  FDistinct.Free;
  inherited Destroy;
end;

procedure TD3BackendLog.Write(const APrefix, AText: string);
begin
  if Assigned(FEcho) then
    FEcho(APrefix + AText + sLineBreak);
end;

procedure TD3BackendLog.AddWarning(const AText: string);
var
  LIndex: Integer;
begin
  Inc(FWarnings);
  Write(SWarningPrefix, AText);
  if FDistinct.Find(AText, LIndex) then
    Exit;
  FDistinct.Add(AText);
  FOrder.Add(AText);
end;

procedure TD3BackendLog.Info(const AText: string);
begin
  Inc(FLines);
  Write(SLinePrefix, AText);
end;

procedure TD3BackendLog.Warning(const AText: string);
begin
  AddWarning(AText);
end;

procedure TD3BackendLog.DevWarning(const AText: string);
begin
  AddWarning(AText);
end;

procedure TD3BackendLog.Error(const AText: string);
begin
  AddWarning(AText);
end;

end.
