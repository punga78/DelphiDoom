{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the messages of the Pascal Script compiler         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.PascalScriptMessages;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.Resource.Types;

type
  /// <summary>
  ///   Reads the text the compilers ddc_*.dll give back: one message a line, as
  ///   TPSPascalCompilerMessage.MessageToString writes it, "[Error] Module(row:col): text"
  ///   ([Warning], [Hint], [Info]), after "Pos: 000044 Compiler: " in the DLLs. A line in another
  ///   form is kept whole as an information
  /// </summary>
  TMcpPascalScriptMessages = class sealed
  public
    /// <summary>The messages of AText, in order; empty lines are skipped</summary>
    class function Parse(const AText: string): TArray<TMcpScriptMessage>; static;
    /// <summary>One line; false when it is not in the form of Pascal Script</summary>
    class function TryParseLine(const ALine: string; out AMessage: TMcpScriptMessage): Boolean; static;
  end;

implementation

const
  KIND_NAMES: array[TMcpScriptMessageKind] of string = ('Error', 'Warning', 'Hint', 'Info');

{ TMcpPascalScriptMessages }

class function TMcpPascalScriptMessages.TryParseLine(const ALine: string; out AMessage: TMcpScriptMessage): Boolean;
var
  LClose: Integer;
  LKindName: string;
  LKind: TMcpScriptMessageKind;
  LCandidate: TMcpScriptMessageKind;
  LFound: Boolean;
  LOpen: Integer;
  LColon: Integer;
  LEnd: Integer;
  LRest: string;
  LLine: Integer;
  LColumn: Integer;
begin
  AMessage := Default(TMcpScriptMessage);
  Result := False;
  // the DLLs put "Pos: 000044 Compiler: " (the offset in the text) before the message
  LOpen := Pos('[', ALine);
  if LOpen = 0 then
    Exit;
  LClose := Pos(']', ALine, LOpen);
  if LClose < LOpen + 2 then
    Exit;
  LKindName := Copy(ALine, LOpen + 1, LClose - LOpen - 1);
  LFound := False;
  LKind := TMcpScriptMessageKind.Information;
  for LCandidate := Low(TMcpScriptMessageKind) to High(TMcpScriptMessageKind) do
    if SameText(KIND_NAMES[LCandidate], LKindName) then
    begin
      LKind := LCandidate;
      LFound := True;
      Break;
    end;
  if not LFound then
    Exit;

  LRest := TrimLeft(Copy(ALine, LClose + 1, MaxInt));
  // "Module(row:col): text": the module can be empty (the main script of the DLLs)
  LOpen := Pos('(', LRest);
  LEnd := Pos('):', LRest);
  if (LOpen = 0) or (LEnd < LOpen) then
    Exit;
  LColon := Pos(':', LRest, LOpen);
  if (LColon = 0) or (LColon > LEnd) then
    Exit;
  if not TryStrToInt(Copy(LRest, LOpen + 1, LColon - LOpen - 1), LLine) or
    not TryStrToInt(Copy(LRest, LColon + 1, LEnd - LColon - 1), LColumn) then
    Exit;

  AMessage.Kind := LKind;
  AMessage.FileName := Copy(LRest, 1, LOpen - 1);
  AMessage.Line := LLine;
  AMessage.Column := LColumn;
  AMessage.Text := Trim(Copy(LRest, LEnd + 2, MaxInt));
  Result := True;
end;

class function TMcpPascalScriptMessages.Parse(const AText: string): TArray<TMcpScriptMessage>;
var
  LLine: string;
  LMessage: TMcpScriptMessage;
begin
  Result := nil;
  for LLine in AText.Split([#13#10, #10, #13]) do
  begin
    if Trim(LLine) = '' then
      Continue;
    if not TryParseLine(Trim(LLine), LMessage) then
    begin
      LMessage := Default(TMcpScriptMessage);
      LMessage.Kind := TMcpScriptMessageKind.Information;
      LMessage.Text := Trim(LLine);
    end;
    Result := Result + [LMessage];
  end;
end;

end.
