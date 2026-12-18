{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - the command line that remembers          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.Queried;

{$I DelphiDoom.CommandLine.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.CommandLine.QueriedCommandLine.Intf;

type
  /// <summary>
  ///   Answers with the command line attached to it and remembers the parameters that were
  ///   asked for (what M_CheckParm did with its list of known parameters). Without an attached
  ///   command line every parameter is absent
  /// </summary>
  TQueriedCommandLine = class(TInterfacedObject, ICommandLine, IQueriedCommandLine)
  strict private
    FInner: ICommandLine;
    FNames: TList<string>;
    procedure Remember(const AName: string);
  public
    /// <summary>
    /// Creates the object with no command line attached, so that every parameter is absent.
    /// </summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    /// Number of arguments of the attached command line, or 0 before Attach.
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    /// The argument of the attached command line.
    /// </summary>
    /// <exception cref="ECommandLineException">No command line is attached yet.</exception>
    function GetItem(AIndex: Integer): string;
    /// <summary>
    /// Records the name as queried and returns its position in the attached command line.
    /// </summary>
    /// <returns>0 if the parameter is absent or no command line is attached.</returns>
    function IndexOf(const AName: string): Integer;
    /// <summary>
    /// Records the name as queried and tells whether the parameter is present.
    /// </summary>
    function Has(const AName: string): Boolean;
    /// <summary>
    /// Records the name as queried and returns the values that follow it; nil if absent or not
    /// attached.
    /// </summary>
    function ValuesAfter(const AName: string): TArray<string>;
    /// <summary>
    /// The text of the attached command line, or an empty string before Attach.
    /// </summary>
    function Text: string;
    /// <summary>
    /// Sets the command line that answers from now on; it may be called again to replace it.
    /// </summary>
    procedure Attach(const ACommandLine: ICommandLine);
    /// <summary>
    /// Parameter names asked for so far, one per name ignoring case, in order of first query.
    /// </summary>
    function QueriedNames: TArray<string>;
  end;

implementation

uses
  DelphiDoom.CommandLine.Types;

const
  SNoCommandLine = 'The command line was not attached yet: argument %d does not exist';

{ TQueriedCommandLine }

constructor TQueriedCommandLine.Create;
begin
  inherited Create;
  FNames := TList<string>.Create;
end;

destructor TQueriedCommandLine.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

procedure TQueriedCommandLine.Remember(const AName: string);
var
  LIndex: Integer;
begin
  // the same comparison of the old list of parameters (TDStrings.IndexOf)
  for LIndex := 0 to FNames.Count - 1 do
    if AnsiCompareText(FNames[LIndex], AName) = 0 then
      Exit;
  FNames.Add(AName);
end;

procedure TQueriedCommandLine.Attach(const ACommandLine: ICommandLine);
begin
  FInner := ACommandLine;
end;

function TQueriedCommandLine.QueriedNames: TArray<string>;
begin
  Result := FNames.ToArray;
end;

function TQueriedCommandLine.GetCount: Integer;
begin
  if Assigned(FInner) then
    Result := FInner.Count
  else
    Result := 0;
end;

function TQueriedCommandLine.GetItem(AIndex: Integer): string;
begin
  if not Assigned(FInner) then
    raise ECommandLineException.CreateFmt(SNoCommandLine, [AIndex]);
  Result := FInner[AIndex];
end;

function TQueriedCommandLine.IndexOf(const AName: string): Integer;
begin
  Remember(AName);
  if Assigned(FInner) then
    Result := FInner.IndexOf(AName)
  else
    Result := 0;
end;

function TQueriedCommandLine.Has(const AName: string): Boolean;
begin
  Result := IndexOf(AName) > 0;
end;

function TQueriedCommandLine.ValuesAfter(const AName: string): TArray<string>;
begin
  Remember(AName);
  if Assigned(FInner) then
    Result := FInner.ValuesAfter(AName)
  else
    Result := nil;
end;

function TQueriedCommandLine.Text: string;
begin
  if Assigned(FInner) then
    Result := FInner.Text
  else
    Result := '';
end;

end.
