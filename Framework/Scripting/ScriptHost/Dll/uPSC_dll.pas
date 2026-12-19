// stile-ok: S02 Pascal Script di terzi, licenza non dichiarata (docs\LICENZE.md)
{ Compiletime DLL importing support }
unit uPSC_dll;

{$I PascalScript.inc}
interface
{

  Function FindWindow(c1, c2: PChar): Cardinal; external 'FindWindow@user32.dll stdcall';

}
uses
  ps_compiler, ps_utils, ps_defs;

{$IFDEF DELPHI3UP }
resourceString
{$ELSE }
const
{$ENDIF }
  RPS_Invalid_External = 'Invalid External';
  RPS_InvalidCallingConvention = 'Invalid Calling Convention';

//==============================================================================
//
// DllExternalProc
//
//==============================================================================
function DllExternalProc(ASender: TPSPascalCompiler; ADecl: TPSParametersDecl; const AOriginalName, AExternal: TbtString): TPSRegProc;

type
  TDllCallingConvention = (
    clRegister,
    clPascal,
    ClCdecl,
    ClStdCall
  );

var
  DefaultCC: TDllCallingConvention;

//==============================================================================
//
// RegisterDll_Compiletime
//
//==============================================================================
procedure RegisterDll_Compiletime(ACs: TPSPascalCompiler);

implementation


//==============================================================================
//
// rpos
//
//==============================================================================
function rpos(ACh: TbtChar; const AText: TbtString): Longint;
var
  LI: Longint;
begin
  for LI := Length(AText) downto 1 do
    if AText[LI] = ACh then
    begin
      Result := LI;
      Exit;
    end;
  Result := 0;
end;

//==============================================================================
//
// RemoveQuotes
//
//==============================================================================
function RemoveQuotes(AText: TbtString): TbtString;
begin
  Result := AText;
  if Result = '' then
    Exit;
  if Result[1] = '"' then
    Delete(Result, 1, 1);
  if (Result <> '') and (Result[Length(Result)] = '"') then
    Delete(Result, Length(Result), 1);
end;

//==============================================================================
//
// DllExternalProc
//
//==============================================================================
function DllExternalProc(ASender: TPSPascalCompiler; ADecl: TPSParametersDecl; const AOriginalName, AExternal: TbtString): TPSRegProc;
var
  LFuncName,
  LName,
  LFuncCC, LS, LS2: AnsiString;
  LCC: TDllCallingConvention;
  LDelayLoad, LLoadWithAlteredSearchPath: Boolean;
begin
  LName := FastUpperCase(AOriginalName);
  LDelayLoad := False;
  LLoadWithAlteredSearchPath := False;
  LFuncCC := AExternal;

  if (Pos(TbtChar('@'), LFuncCC) = 0) then
  begin
    ASender.MakeError('', ecCustomError, TbtString(RPS_Invalid_External));
    Result := nil;
    Exit;
  end;
  LFuncName := Copy(LFuncCC, 1, rpos('@', LFuncCC) - 1) + #0;
  Delete(LFuncCC, 1, Length(LFuncName));
  if PSCharPos(TbtChar(' '), LFuncCC) <> 0 then
  begin
    if LFuncCC[1] = '"' then
    begin
      Delete(LFuncCC, 1, 1);
      LFuncName := RemoveQuotes(Copy(LFuncCC, 1, PSCharPos(TbtChar('"'), LFuncCC) - 1)) + #0 + LFuncName;
      Delete(LFuncCC,1, PSCharPos(TbtChar('"'), LFuncCC));
      if (LFuncCC <> '') and (LFuncCC[1] = ' ') then
        Delete(LFuncCC, 1, 1);
    end
    else
    begin
      LFuncName := Copy(LFuncCC, 1, PSCharPos(TbtChar(' '), LFuncCC) - 1) + #0 + LFuncName;
      Delete(LFuncCC, 1, PSCharPos(TbtChar(' '), LFuncCC));
    end;
    if PSCharPos(TbtChar(' '), LFuncCC) > 0 then
    begin
      LS := Copy(LFuncCC, PSCharPos(TbtChar(' '), LFuncCC) + 1, MaxInt);
      LFuncCC := FastUpperCase(Copy(LFuncCC, 1, PSCharPos(TbtChar(' '), LFuncCC) - 1));
      Delete(LFuncCC, PSCharPos(TbtChar(' '), LFuncCC), MaxInt);
      repeat
        if PSCharPos(TbtChar(' '), LS) > 0 then
        begin
          LS2 := Copy(LS, 1, PSCharPos(TbtChar(' '), LS) - 1);
          Delete(LS, 1, PSCharPos(TbtChar(' '), LS));
        end
        else
        begin
          LS2 := LS;
          LS := '';
        end;
        if FastUpperCase(LS2) = 'DELAYLOAD' then
          LDelayLoad := True
{$IFNDEF LINUX}
        else
        if FastUpperCase(LS2) = 'LOADWITHALTEREDSEARCHPATH' then
          LLoadWithAlteredSearchPath := True
{$ENDIF}
        else
        begin
          ASender.MakeError('', ecCustomError, TbtString(RPS_Invalid_External));
          Result := nil;
          Exit;
        end;
      until LS = '';

    end
    else
      LFuncCC := FastUpperCase(LFuncCC);
    if LFuncCC = 'STDCALL' then
      LCC := ClStdCall
    else if LFuncCC = 'CDECL' then
      LCC := ClCdecl
    else if LFuncCC = 'REGISTER' then
      LCC := clRegister
    else if LFuncCC = 'PASCAL' then
      LCC := clPascal
    else
    begin
      ASender.MakeError('', ecCustomError, TbtString(RPS_InvalidCallingConvention));
      Result := nil;
      Exit;
    end;
  end
  else
  begin
    LFuncName := RemoveQuotes(LFuncCC) + #0 + LFuncName;
    LFuncCC := '';
    LCC := DefaultCC;
  end;
  LFuncName := 'dll:' + LFuncName + TbtChar(LCC) + TbtChar(bytebool(LDelayLoad)) + TbtChar(bytebool(LLoadWithAlteredSearchPath)) + declToBits(ADecl);
  Result := TPSRegProc.Create;
  Result.ImportDecl := LFuncName;
  Result.Decl.Assign(ADecl);
  Result.Name := LName;
  Result.OrgName := AOriginalName;
  Result.ExportName := False;
end;

//==============================================================================
//
// RegisterDll_Compiletime
//
//==============================================================================
procedure RegisterDll_Compiletime(ACs: TPSPascalCompiler);
begin
  ACs.OnExternalProc := DllExternalProc;
  ACs.AddFunction('procedure UnloadDll(S: string)');
  ACs.AddFunction('function DllGetLastError: LongInt');
end;

begin
  DefaultCc := clRegister;
end.

