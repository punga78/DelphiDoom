{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - what the backend prints                        }
{                                                                              }
{  The ILog of the backend in the modes with a renderer: the lines are         }
{  counted and the distinct warnings kept for the summary; nothing goes to the }
{  output of the program. Written for this repository; licensed under the GNU  }
{  General Public License, version 2 or later.                                 }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.BackendLog;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Classes,
  DelphiDoom.Logging.Intf;

type
  /// <summary>An ILog that counts: the lines printed, the warnings, the distinct warnings in their order</summary>
  TD3BackendLog = class(TInterfacedObject, ILog)
  strict private
    FLines: Integer;
    FWarnings: Integer;
    FDistinct: TStringList;
    FOrder: TStringList;
    procedure AddWarning(const AText: string);
  public
    /// <summary>An empty log</summary>
    constructor Create;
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

{ TD3BackendLog }

constructor TD3BackendLog.Create;
begin
  inherited Create;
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

procedure TD3BackendLog.AddWarning(const AText: string);
var
  LIndex: Integer;
begin
  Inc(FWarnings);
  if FDistinct.Find(AText, LIndex) then
    Exit;
  FDistinct.Add(AText);
  FOrder.Add(AText);
end;

procedure TD3BackendLog.Info(const AText: string);
begin
  Inc(FLines);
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
