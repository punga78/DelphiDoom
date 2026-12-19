// stile-ok: S02 Pascal Script di terzi, licenza non dichiarata (docs\LICENZE.md)
unit uPSR_dll;

{$I PascalScript.inc}
interface

uses
  ps_runtime, ps_utils, ps_defs;

//==============================================================================
//
// RegisterDLLRuntime
//
//==============================================================================
procedure RegisterDLLRuntime(ACaller: TPSExec);

//==============================================================================
//
// RegisterDLLRuntimeEx
//
//==============================================================================
procedure RegisterDLLRuntimeEx(ACaller: TPSExec; AAddDllProcImport, ARegisterUnloadDLL: Boolean);

//==============================================================================
//
// ProcessDllImport
//
//==============================================================================
function ProcessDllImport(ACaller: TPSExec; AP: TPSExternalProcRec): Boolean;

//==============================================================================
//
// ProcessDllImportEx
//
//==============================================================================
function ProcessDllImportEx(ACaller: TPSExec; AP: TPSExternalProcRec; AForceDelayLoad: Boolean): Boolean;

//==============================================================================
//
// UnloadDLL
//
//==============================================================================
procedure UnloadDLL(ACaller: TPSExec; const ASname: TbtString);

//==============================================================================
//
// UnloadProc
//
//==============================================================================
function UnloadProc(ACaller: TPSExec; AP: TPSExternalProcRec; AGlobal, AStack: TPSStack): Boolean;

implementation

uses
  ps_dll,
{$IFDEF UNIX}
  Unix, baseunix, dynlibs, termio, sockets;
{$ELSE}
{$IFDEF KYLIX}SysUtils;
{$ELSE}Windows;
{$ENDIF}
{$ENDIF}

{
p^.Ext1 contains the pointer to the Proc function
p^.ExportDecl:
  'dll:'+DllName+#0+FunctionName+#0+chr(Cc)+Chr(DelayLoad)+Chr(AlternateSearchPath)+VarParams
}

type
  PLoadedDll = ^TLoadedDll;
  TLoadedDll = record
    dllnamehash: Longint;
    dllname: TbtString;
    dllhandle: THandle;
    pakdll: boolean;
  end;
  TMyExec = class(TPSExec);
  PInteger = ^Integer;

//==============================================================================
//
// LastErrorFree
//
//==============================================================================
procedure LastErrorFree(ASender: TPSExec; AP: PInteger);
begin
  dispose(AP);
end;

//==============================================================================
//
// DLLSetLastError
//
//==============================================================================
procedure DLLSetLastError(ASender: TPSExec; AP: Integer);
var
  LPz: PInteger;
begin
  LPz := ASender.FindProcResource(@LastErrorFree);
  if not Assigned(LPz) then
  begin
    new(LPz);
    ASender.AddResource(@LastErrorFree, LPz);
  end;
  LPz^ := AP;
end;

//==============================================================================
//
// DLLGetLastError
//
//==============================================================================
function DLLGetLastError(ASender: TPSExec): Integer;
var
  LPz: PInteger;
begin
  LPz := ASender.FindProcResource(@LastErrorFree);
  if not Assigned(LPz) then
    Result := 0
  else
    Result := LPz^;
end;

//==============================================================================
//
// DllFree
//
//==============================================================================
procedure DllFree(ASender: TPSExec; AP: PLoadedDll);
begin
  FreeLibrary(AP^.dllhandle);
  Dispose(AP);
end;

//==============================================================================
//
// LoadDll
//
//==============================================================================
function LoadDll(ACaller: TPSExec; AP: TPSExternalProcRec): Boolean;
var
  LS, LS2, LS3: TbtString;
  LH, LI: Longint;
  LPh: PLoadedDll;
  LDllhandle: THandle;
  LLoadwithalteredsearchpath: Boolean;
  LPakdll: boolean;
{$IFNDEF UNIX}
  LFileName: String;
{$ENDIF}
begin
  LS := AP.Decl;
  Delete(LS, 1, 4);
  LS2 := Copy(LS, 1, PSCharPos(TbtChar(#0), LS) - 1);
  Delete(LS, 1, Length(LS2) + 1);
  LH := makehash(LS2);
  LS3 := Copy(LS, 1, PSCharPos(TbtChar(#0), LS) - 1);
  Delete(LS, 1, Length(LS3) + 1);
  LLoadwithalteredsearchpath := bytebool(LS[3]);
  LI := 2147483647; // maxint
  LDllhandle := 0;
  repeat
    LPh := ACaller.FindProcResource2(@dllFree, LI);
    if not Assigned(LPh) then
    begin
      if LS2 = '' then
      begin
        // don't pass an empty FileName to LoadLibrary, just treat it as uncallable
        AP.Ext2 := Pointer(1);
        Result := False;
        Exit;
      end;

{$IFDEF UNIX}
      {$DEFINE UNIX_OR_KYLIX}
{$ENDIF}
{$IFDEF KYLIX}
      {$DEFINE UNIX_OR_KYLIX}
{$ENDIF}

{$IFDEF UNIX_OR_KYLIX}
      LDllhandle := LoadLibrary(PChar(LS2));
{$ELSE}
{$IFDEF UNICODE}
      if Copy(LS2, 1, 6) = '<utf8>' then
        LFileName := UTF8ToUnicodeString(Copy(LS2, 7, Maxint))
      else
        LFileName := string(LS2);
{$ELSE}
      LFileName := LS2;
{$ENDIF}
      LDllhandle := PS_PAKLoadDll(LFileName);
      if LDllhandle = 0 then
      begin
        LPakdll := false;
        if LLoadwithalteredsearchpath then
          LDllhandle := LoadLibraryEx(PChar(LFileName), 0, LOAD_WITH_ALTERED_SEARCH_PATH)
        else
          LDllhandle := LoadLibrary(PChar(LFileName));
      end
      else
        LPakdll := true;
{$ENDIF}
      if LDllhandle = 0 then
      begin
        AP.Ext2 := Pointer(1);
        Result := False;
        Exit;
      end;
      new(LPh);
      LPh^.dllnamehash := LH;
      LPh^.dllname := LS2;
      LPh^.dllhandle := LDllhandle;
      LPh^.pakdll := LPakdll;
      ACaller.AddResource(@DllFree, LPh);
    end;
    if (LPh^.dllnamehash = LH) and (LPh^.dllname = LS2) then
    begin
      LDllhandle := LPh^.dllhandle;
    end;
  until LDllhandle <> 0;
  AP.Ext1 := GetProcAddress(LDllhandle, pansichar(LS3));
  if not Assigned(AP.Ext1) then
  begin
    AP.Ext2 := Pointer(1);
    Result := False;
    Exit;
  end;
  Result := True;
end;

//==============================================================================
//
// DllProc
//
//==============================================================================
function DllProc(ACaller: TPSExec; AP: TPSExternalProcRec; AGlobal, AStack: TPSStack): Boolean;
var
  LI: Longint;
  LMyList: TIfList;
  LN: PPSVariantIFC;
  LCurrStack: Cardinal;
  LCc: TPSCallingConvention;
  LS: TbtString;
begin
  if Assigned(AP.Ext2) then // error
  begin
    Result := False;
    Exit;
  end;
  if not Assigned(AP.Ext1) then
  begin
    if not LoadDll(ACaller, AP) then
    begin
      Result := False;
      Exit;
    end;
  end;
  LS := AP.Decl;
  Delete(LS, 1, PSCharPos(TbtChar(#0), LS));
  Delete(LS, 1, PSCharPos(TbtChar(#0), LS));
  if Length(LS) < 2 then
  begin
    Result := False;
    Exit;
  end;
  LCc := TPSCallingConvention(LS[1]);
  Delete(LS, 1, 3); // cc + delayload + alternatesearchpath (delayload might also be forced!)
  LCurrStack := Cardinal(AStack.Count) - Cardinal(Length(LS));
  if LS[1] = #0 then
    Inc(LCurrStack);
  LMyList := tIfList.Create;
  for LI := 2 to Length(LS) do
  begin
    LMyList.Add(nil);
  end;
  for LI := Length(LS) downto 2 do
  begin
    LMyList[LI - 2] := NewPPSVariantIFC(AStack[LCurrStack], LS[LI] <> #0);
    Inc(LCurrStack);
  end;
  if LS[1] <> #0 then
  begin
    LN := NewPPSVariantIFC(AStack[LCurrStack], True);
  end
  else
    LN := nil;
  try
    TMYExec(ACaller).InnerfuseCall(nil, AP.Ext1, LCc, LMyList, LN);
{$IFNDEF UNIX}
    DLLSetLastError(ACaller, GetLastError);
{$ENDIF}
  finally
    DisposePPSvariantIFC(LN);
    DisposePPSVariantIFCList(LMyList);
  end;
  Result := True;
end;

//==============================================================================
//
// ProcessDllImport
//
//==============================================================================
function ProcessDllImport(ACaller: TPSExec; AP: TPSExternalProcRec): Boolean;
begin
  Result := ProcessDllImportEx(ACaller, AP, False);
end;

//==============================================================================
//
// ProcessDllImportEx
//
//==============================================================================
function ProcessDllImportEx(ACaller: TPSExec; AP: TPSExternalProcRec; AForceDelayLoad: Boolean): Boolean;
var
  LDelayLoad: Boolean;
  LS: TbtString;
begin
  if not AForceDelayLoad then
  begin
    LS := AP.Decl;
    Delete(LS, 1, PSCharPos(TbtChar(#0), LS));
    Delete(LS, 1, PSCharPos(TbtChar(#0), LS));
    LDelayLoad := bytebool(LS[2]);
  end
  else
    LDelayLoad := True;

  if LDelayLoad then
  begin
    AP.ProcPtr := DllProc;
    Result := True;
  end
  else
  begin
    AP.ProcPtr := DllProc;
    Result := LoadDll(ACaller, AP);
  end;
end;

//==============================================================================
//
// GetLastErrorProc
//
//==============================================================================
function GetLastErrorProc(ACaller: TPSExec; AP: TPSExternalProcRec; AGlobal, AStack: TPSStack): Boolean;
begin
  AStack.SetInt(-1, DLLGetLastError(ACaller));
  Result := True;
end;

//==============================================================================
//
// UnloadDLL
//
//==============================================================================
procedure UnloadDLL(ACaller: TPSExec; const ASname: TbtString);
var
  LH, LI: Longint;
  LPv: TPSProcRec;
  LPh: PLoadedDll;
  LS: TbtString;
begin
  for LI := ACaller.GetProcCount - 1 downto 0 do
  begin
    LPv := ACaller.GetProcNo(LI);
    if not (LPv is TPSExternalProcRec) then
      Continue;
    if @TPSExternalProcRec(LPv).ProcPtr <> @DllProc then
      Continue;
    LS := (TPSExternalProcRec(LPv).Decl);
    Delete(LS, 1, 4);
    if Copy(LS, 1, PSCharPos(TbtChar(#0), LS) - 1) = ASname then
    begin
      TPSExternalProcRec(LPv).Ext1 := nil;
    end;
  end;
  LH := MakeHash(ASname);
  LI := 2147483647; // maxint
  repeat
    LPh := ACaller.FindProcResource2(@dllFree, LI);
    if not Assigned(LPh) then
      Break;
    if (LPh.dllnamehash = LH) and (LPh.dllname = ASname) then
    begin
      if LPh.pakdll then
        PS_PAKUnLoadDll(string(LPh.dllname))
      else
        FreeLibrary(LPh^.dllhandle);
      ACaller.DeleteResource(LPh);
      dispose(LPh);
    end;
  until False;
end;

//==============================================================================
//
// UnloadProc
//
//==============================================================================
function UnloadProc(ACaller: TPSExec; AP: TPSExternalProcRec; AGlobal, AStack: TPSStack): Boolean;
begin
  UnloadDLL(ACaller, AStack.GetAnsiString(-1));
  Result := True;
end;

//==============================================================================
//
// RegisterDLLRuntime
//
//==============================================================================
procedure RegisterDLLRuntime(ACaller: TPSExec);
begin
  RegisterDLLRuntimeEx(ACaller, True, True);
end;

//==============================================================================
//
// RegisterDLLRuntimeEx
//
//==============================================================================
procedure RegisterDLLRuntimeEx(ACaller: TPSExec; AAddDllProcImport, ARegisterUnloadDLL: Boolean);
begin
  if AAddDllProcImport then
    ACaller.AddSpecialProcImport('dll', @ProcessDllImport, nil);
  if ARegisterUnloadDLL then
    ACaller.RegisterFunctionName('UnloadDll', UnloadProc, nil, nil);
  ACaller.RegisterFunctionName('DllGetLastError', GetLastErrorProc, nil, nil);
end;

end.

