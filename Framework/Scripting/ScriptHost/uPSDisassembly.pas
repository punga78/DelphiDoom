// stile-ok: S02 Pascal Script di terzi, licenza non dichiarata (docs\LICENZE.md)
unit uPSDisassembly;
{$I PascalScript.inc}

interface

uses
  ps_runtime, ps_utils, SysUtils, ps_defs;

//==============================================================================
//
// IFPS3DataToText
//
//==============================================================================
function IFPS3DataToText(const AInput: tbtstring; var AOutput: string): Boolean;

implementation

uses
  DelphiDoom.ScriptHost.Exec;

type
  TMyPSExec = class(TDoomExec)
    function ImportProc(const AName: ShortString; AProc: TIFExternalProcRec): Boolean; override;
  end;

//==============================================================================
//
// Debug2Str
//
//==============================================================================
function Debug2Str(const AText: string): string;
var
  LI: Integer;
begin
  Result := '';
  for LI := 1 to Length(AText) do
  begin
    if (AText[LI] < #32) or (AText[LI] > #128) then
      Result := Result + '\' + IntToHex(Ord(AText[LI]), 2)
    else if AText[LI] = '\' then
      Result := Result + '\\'
    else
      Result := Result + AText[LI];
  end;
end;

//==============================================================================
//
// SpecImportProc
//
//==============================================================================
function SpecImportProc(Sender: TObject; AP: TIFExternalProcRec): Boolean; forward;

//==============================================================================
//
// MyFloatToStr
//
//==============================================================================
function MyFloatToStr(AValue: Extended): string;
begin
  try
    Result := SysUtils.FloatToStr(AValue);
  except
    Result := 'NaNa';
  end;
end;

//==============================================================================
//
// IFPS3DataToText
//
//==============================================================================
function IFPS3DataToText(const AInput: tbtstring; var AOutput: string): Boolean;
var
  LI: TMyPSExec;

  procedure WriteOutPut(const AText: string);
  begin
    AOutput := AOutput + AText + #13#10;
  end;

  function BT2S(AP: PIFTypeRec): string;
  var
    LI: Longint;
  begin
    case AP.BaseType of
      btU8: Result := 'U8';
      btS8: Result := 'S8';
      btU16: Result := 'U16';
      btS16: Result := 'S16';
      btU32: Result := 'U32';
      btS32: Result := 'S32';
{$IFNDEF PS_NOINT64}
      bts64: Result := 'S64';
{$ENDIF}
      btChar: Result :=
{$IFDEF PS_PANSICHAR}'AnsiChar'
{$ELSE}'Char'
{$ENDIF};
{$IFNDEF PS_NOWIDESTRING}
      btWideChar: Result := 'WideChar';
      btWideString: Result := 'WideString';
{$ENDIF}
      btSet: Result := 'Set';
      btSingle: Result := 'Single';
      btDouble: Result := 'Double';
      btExtended: Result := 'Extended';
      btString: Result := 'String';
      btRecord:
        begin
          Result := 'Record(';
          for LI := 0 to TPSTypeRec_Record(AP).FieldTypes.Count-1 do
          begin
            if LI <> 0 then
              Result := Result + ',';
            Result := Result + BT2S(PIFTypeRec(TPSTypeRec_Record(AP).FieldTypes[LI]));
          end;
          Result := Result + ')';
        end;
      btArray: Result := 'Array of ' + BT2S(TPSTypeRec_Array(AP).ArrayType);
      btResourcePointer: Result := 'ResourcePointer';
      btPointer: Result := 'Pointer';
      btVariant: Result := 'Variant';
      btClass: Result := 'Class';
      btProcPtr: Result := 'ProcPtr';
      btStaticArray: Result := 'StaticArray[' + IntToStr(TPSTypeRec_StaticArray(AP).Size) + '] of ' + BT2S(TPSTypeRec_Array(AP).ArrayType);
      btPChar: Result := 'PChar';
      btCurrency: Result := 'Currency';
      btUnicodeString: Result := 'UnicodeString';
      btInterface: Result := 'Interface';
      btType: Result := 'Type';
      btEnum: Result := 'Enum';
      btExtClass: Result := 'ExtClass';
    else
      Result := 'Unknown ' + IntToStr(AP.BaseType);
    end;
  end;

  procedure WriteTypes;
  var
    LT: Longint;
  begin
    WriteOutPut('[TYPES]');
    for LT := 0 to LI.FTypes.Count -1 do
    begin
      if PIFTypeRec(LI.FTypes[LT]).ExportName <> '' then
        WriteOutPut('Type [' + IntToStr(LT) + ']: ' + BT2S(PIFTypeRec(LI.FTypes[LT])) + ' Export: ' + string(PIFTypeRec(LI.FTypes[LT]).ExportName))
      else
        WriteOutPut('Type [' + IntToStr(LT) + ']: ' + BT2S(PIFTypeRec(LI.FTypes[LT])));
    end;
  end;

  procedure WriteVars;
  var
    LT: Longint;

    function FindType(AP: Pointer): Cardinal;
    var
      LT: Longint;
    begin
      Result := Cardinal(-1);
      for LT := 0 to LI.FTypes.Count -1 do
      begin
        if AP = LI.FTypes[LT] then
        begin
          Result := LT;
          Exit;
        end;
      end;
    end;

  begin
    WriteOutPut('[VARS]');
    for LT := 0 to LI.FGlobalVars.count -1 do
    begin
      WriteOutPut('Var [' + IntToStr(LT) + ']: ' + IntToStr(FindType(PIFVariant(LI.FGlobalVars[LT])^.FType)) + ' ' + BT2S(PIFVariant(LI.FGlobalVars[LT])^.Ftype) + ' ' + string(PIFVariant(LI.FGlobalVars[LT])^.Ftype.ExportName));
    end;
  end;

  procedure WriteProcs;
  var
    LT: Longint;

    procedure WriteProc(AProc: TPSProcRec);
    var
      LSc, LCP: Cardinal;
      function ReadData(var AData; ALen: Cardinal): Boolean;
      begin
        if LCP + ALen <= TPSInternalProcRec(AProc).Length then
        begin
          Move(TPSInternalProcRec(AProc).Data[LCP], AData, ALen);
          LCP := LCP + ALen;
          Result := True;
        end
        else
          Result := False;
      end;

      function ReadByte(var AB: Byte): Boolean;
      begin
        if LCP < TPSInternalProcRec(AProc).Length then
        begin
          AB := TPSInternalProcRec(AProc).Data^[LCP];
          Inc(LCP);
          Result := True;
        end
        else
          Result := False;
      end;

      function ReadLong(var AB: Cardinal): Boolean;
      begin
        if LCP + 3 < TPSInternalProcRec(AProc).Length then
        begin
          AB := Cardinal((@TPSInternalProcRec(AProc).Data[LCP])^);
          Inc(LCP, 4);
          Result := True;
        end
        else
          Result := False;
      end;

      function ReadWriteVariable: string;
      var
        LVarType: byte;
        L1, L2: Cardinal;

        function ReadVar(AType: Cardinal): string;
        var
          LF: PIFTypeRec;
          LB: byte;
          LW: word;
          LL: Cardinal;
{$IFNDEF PS_NOINT64}
          LFf: Int64;
{$ENDIF}
          LE: extended;
          LE80: TExtended80Rec; // an Extended on disk: 10 bytes at 32 and at 64 bit
          LSs: single;
          LD: double;
          LS: ansistring;
          LC: char;
{$IFNDEF PS_NOWIDESTRING}
          LWc: WideChar;
          LWs: WideString;
{$ENDIF}
        begin
          Result := '';
          LF:= LI.FTypes[AType];
          if not Assigned(LF) then
            Exit;
          case LF.BaseType of
            btProcPtr:
              begin
                if not ReadData(LL, 4) then
                  Exit;
                Result := 'PROC: ' + IntToStr(LL);
              end;
            btU8:
              begin
                if not ReadData(LB, 1) then
                  Exit;
                Result := IntToStr(tbtu8(LB));
              end;
            btS8:
              begin
                if not ReadData(LB, 1) then
                  Exit;
                Result := IntToStr(tbts8(LB));
              end;
            btU16:
              begin
                if not ReadData(LW, 2) then
                  Exit;
                Result := IntToStr(tbtu16(LW));
              end;
            btS16:
              begin
                if not ReadData(LW, 2) then
                  Exit;
                Result := IntToStr(tbts16(LW));
              end;
            btU32:
              begin
                if not ReadData(LL, 4) then
                  Exit;
                Result := IntToStr(tbtu32(LL));
              end;
            btS32:
              begin
                if not ReadData(LL, 4) then
                  Exit;
                Result := IntToStr(tbts32(LL));
              end;
{$IFNDEF PS_NOINT64}
            bts64:
              begin
                if not ReadData(LFf, 8) then
                  Exit;
                Result := IntToStr(LFf);
              end;
{$ENDIF}
            btSingle:
              begin
                if not ReadData(LSs, Sizeof(tbtsingle)) then
                  Exit;
                Result := MyFloatToStr(LSs);
              end;
            btDouble:
              begin
                if not ReadData(LD, Sizeof(tbtdouble)) then
                  Exit;
                Result := MyFloatToStr(LD);
              end;
            btExtended:
              begin
                if not ReadData(LE80, SizeOf(LE80)) then
                  Exit;
                LE := Extended(LE80);
                Result := MyFloatToStr(LE);
              end;
            btPChar,
            btString:
              begin
                if not ReadData(LL, 4) then
                  Exit;
                SetLength(LS, LL);
                if not ReadData(LS[1], LL) then
                  Exit;
                Result := string(MakeString(LS));
              end;
            btSet:
              begin
                SetLength(LS, TPSTypeRec_Set(LF).aByteSize);
                if not ReadData(LS[1], Length(LS)) then
                  Exit;
                Result := string(MakeString(LS));
              end;
            btChar:
              begin
                if not ReadData(LC, 1) then
                  Exit;
                Result := '#' + IntToStr(Ord(LC));
              end;
{$IFNDEF PS_NOWIDESTRING}
            btWideChar:
              begin
                if not ReadData(LWc, 2) then
                  Exit;
                Result := '#' + IntToStr(Ord(LWc));
              end;
            btWideString:
              begin
                if not ReadData(LL, 4) then
                  Exit;
                SetLength(LWs, LL);
                if not ReadData(LWs[1], LL * 2) then
                  Exit;
                Result := string(MakeWString(LWs));
              end;
{$ENDIF}
          end;
        end;

        function AddressToStr(AValue: Cardinal): String;
        begin
          if AValue < PSAddrNegativeStackStart then
            Result := 'GlobalVar[' + IntToStr(AValue) + ']'
          else
            Result := 'Base[' + IntToStr(Longint(AValue - PSAddrStackStart)) + ']';
        end;

      begin
        Result := '';
        if not ReadByte(LVarType) then
          Exit;
        case LVarType of
          0:
            begin
              if not ReadLong(L1) then
                Exit;
              Result := AddressToStr(L1);
            end;
          1:
            begin
              if not ReadLong(L1) then
                Exit;
              Result := '[' + ReadVar(l1) + ']';
            end;
          2:
            begin
              if not ReadLong(L1) then
                Exit;
              if not ReadLong(L2) then
                Exit;
              Result := AddressToStr(L1) + '.[' + IntToStr(l2) + ']';
            end;
          3:
            begin
              if not ReadLong(l1) then
                Exit;
              if not ReadLong(l2) then
                Exit;
              Result := AddressToStr(L1) + '.' + AddressToStr(l2);
            end;
        end;
      end;

    var
      LB: Byte;
      LS: string;
      LDP, LD1, LD2, LD3, LD4: Cardinal;
    begin
      LCP := 0;
      LSc := 0;
      while True do
      begin
        LDP := LCP;
        if not ReadByte(LB) then
          Exit;
        case LB of
          CM_A:
            begin
{$IFDEF FPC}
              AOutput := AOutput + ' [' + IntToStr(LDP) + '] ASSIGN ' + ReadWriteVariable;
              AOutput := AOutput + ', ' + ReadWriteVariable + #13#10;
{$ELSE}
              WriteOutPut(' [' + IntToStr(LDP) + '] ASSIGN ' + ReadWriteVariable+ ', ' + ReadWriteVariable);
{$ENDIF}
            end;
          CM_CA:
            begin
              if not ReadByte(LB) then
                Exit;
              case LB of
                0: LS:= '+';
                1: LS := '-';
                2: LS := '*';
                3: LS:= '/';
                4: LS:= 'MOD';
                5: LS:= 'SHL';
                6: LS:= 'SHR';
                7: LS:= 'AND';
                8: LS:= 'OR';
                9: LS:= 'XOR';
              else
                Exit;
              end;
              WriteOutPut(' [' + IntToStr(LDP) + '] CALC ' + ReadWriteVariable + ' ' + LS + ' ' + ReadWriteVariable);
            end;
          CM_P:
            begin
              Inc(LSc);
              WriteOutPut(' [' + IntToStr(LDP) + '] PUSH ' + ReadWriteVariable + ' // ' + IntToStr(LSc));
            end;
          CM_PV:
            begin
              Inc(LSc);
              WriteOutPut(' [' + IntToStr(LDP) + '] PUSHVAR ' + ReadWriteVariable + ' // ' + IntToStr(LSc));
            end;
          CM_PO:
            begin
              Dec(LSc);
              WriteOutPut(' [' + IntToStr(LDP) + '] POP // ' + IntToStr(LSc));
            end;
          Cm_C:
            begin
              if not ReadLong(LD1) then
                Exit;
              WriteOutPut(' [' + IntToStr(LDP) + '] CALL ' + IntToStr(LD1));
            end;
          CM_PG:
            begin
              if not ReadLong(LD1) then
                Exit;
              WriteOutPut(' [' + IntToStr(LDP) + '] POP/GOTO currpos + ' + IntToStr(LD1) + ' [' + IntToStr(LCP + LD1) + ']');
            end;
          CM_P2G:
            begin
              if not ReadLong(LD1) then
                Exit;
              WriteOutPut(' [' + IntToStr(LDP) + '] POP2/GOTO currpos + ' + IntToStr(LD1) + ' [' + IntToStr(LCP + LD1) + ']');
            end;
          CM_G:
            begin
              if not ReadLong(LD1) then
                Exit;
              WriteOutPut(' [' + IntToStr(LDP) + '] GOTO currpos + ' + IntToStr(LD1) + ' [' + IntToStr(LCP + LD1) + ']');
            end;
          CM_CG:
            begin
              if not ReadLong(LD1) then
                Exit;
              WriteOutPut(' [' + IntToStr(LDP) + '] COND_GOTO currpos + ' + IntToStr(LD1) + ' ' + ReadWriteVariable + ' [' + IntToStr(LCP + LD1) + ']');
            end;
          CM_CNG:
            begin
              if not ReadLong(LD1) then
                Exit;
              WriteOutPut(' [' + IntToStr(LDP) + '] COND_NOT_GOTO currpos + ' + IntToStr(LD1) + ' ' + ReadWriteVariable + ' [' + IntToStr(LCP + LD1) + ']');
            end;
          CM_R: WriteOutPut(' [' + IntToStr(LDP) + '] RET');
          CM_ST:
            begin
              if not ReadLong(LD1) or not ReadLong(LD2) then
                Exit;
              WriteOutPut(' [' + IntToStr(LDP) + '] SETSTACKTYPE Base[' + IntToStr(LD1) + '] ' + IntToStr(LD2));
            end;
          CM_PT:
            begin
              Inc(LSc);
              if not ReadLong(LD1) then
                Exit;
              WriteOutPut(' [' + IntToStr(LDP) + '] PUSHTYPE ' + IntToStr(LD1) + '(' + BT2S(TPSTypeRec(LI.FTypes[LD1])) + ') // ' + IntToStr(LSc));
            end;
          CM_CO:
            begin
              if not ReadByte(LB) then
                Exit;
              case LB of
                0: LS := '>=';
                1: LS := '<=';
                2: LS := '>';
                3: LS := '<';
                4: LS := '<>';
                5: LS := '=';
                else Exit;
              end;
              WriteOutPut(' [' + IntToStr(LDP) + '] COMPARE into ' + ReadWriteVariable + ': ' + ReadWriteVariable + ' ' + LS + ' ' + ReadWriteVariable);
            end;
          CM_CV:
            begin
              WriteOutPut(' [' + IntToStr(LDP) + '] CALLVAR ' + ReadWriteVariable);
            end;
          CM_INC:
            begin
              WriteOutPut(' [' + IntToStr(LDP) + '] INC ' + ReadWriteVariable);
            end;
          CM_DEC:
            begin
              WriteOutPut(' [' + IntToStr(LDP) + '] DEC ' + ReadWriteVariable);
            end;
          CM_SP:
            begin
              WriteOutPut(' [' + IntToStr(LDP) + '] SETPOINTER ' + ReadWriteVariable + ': ' + ReadWriteVariable);
            end;
          CM_SPC:
            begin
              WriteOutPut(' [' + IntToStr(LDP) + '] SETCOPYPOINTER ' + ReadWriteVariable + ': ' + ReadWriteVariable);
            end;
          CM_IN:
            begin
              WriteOutPut(' [' + IntToStr(LDP) + '] INOT ' + ReadWriteVariable);
            end;
          CM_BN:
            begin
              WriteOutPut(' [' + IntToStr(LDP) + '] BNOT ' + ReadWriteVariable);
            end;
          CM_VM:
            begin
              WriteOutPut(' [' + IntToStr(LDP) + '] MINUS ' + ReadWriteVariable);
            end;
          CM_SF:
            begin
              LS := ReadWriteVariable;
              if not ReadByte(LB) then
                Exit;
              if LB = 0 then
                WriteOutPut(' [' + IntToStr(LDP) + '] SETFLAG ' + LS)
              else
                WriteOutPut(' [' + IntToStr(LDP) + '] SETFLAG NOT ' + LS);
            end;
          CM_FG:
            begin
              if not ReadLong(LD1) then
                Exit;
              WriteOutPut(' [' + IntToStr(LDP) + '] FLAGGOTO currpos + ' + IntToStr(LD1) + ' [' + IntToStr(LCP + LD1) + ']');
            end;
          CM_PUEXH:
            begin
              if not ReadLong(LD1) then
                Exit;
              if not ReadLong(LD2) then
                Exit;
              if not ReadLong(LD3) then
                Exit;
              if not ReadLong(LD4) then
                Exit;
              WriteOutPut(' [' + IntToStr(LDP) + '] PUSHEXCEPTION ' + IntToStr(LD1) + ' ' + IntToStr(LD2) + ' ' + IntToStr(LD3) + ' ' + IntToStr(LD4));
            end;
          cm_poexh:
            begin
              if not ReadByte(LB) then
                Exit;
              WriteOutPut(' [' + IntToStr(LDP) + '] POPEXCEPTION ' + IntToStr(LB));
            end;
        else
          begin
            WriteOutPut(' Disasm Error');
            Break;
          end;
        end;
      end;
    end;

  begin
    WriteOutPut('[PROCS]');
    for LT := 0 to LI.FProcs.Count -1 do
    begin
      if TPSProcRec(LI.FProcs[LT]).ClassType = TIFExternalProcRec then
      begin
        if TPSExternalProcRec(LI.FProcs[LT]). Decl = '' then
          WriteOutPut('Proc [' + IntToStr(LT) + ']: External: ' + string(TPSExternalProcRec(LI.FProcs[LT]).Name))
        else
          WriteOutPut('Proc [' + IntToStr(LT) + ']: External Decl: ' + Debug2Str(string(TIFExternalProcRec(LI.FProcs[LT]).Decl)) + ' ' + string(TIFExternalProcRec(LI.FProcs[LT]).Name));
      end
      else
      begin
        if TPSInternalProcRec(LI.FProcs[LT]).ExportName <> '' then
        begin
          WriteOutPut('Proc [' + IntToStr(LT) + '] Export: ' + string(TPSInternalProcRec(LI.FProcs[LT]).ExportName) + ' ' + string(TPSInternalProcRec(LI.FProcs[LT]).ExportDecl));
        end
        else
          WriteOutPut('Proc [' + IntToStr(LT) + ']');
        Writeproc(LI.FProcs[LT]);
      end;
    end;
  end;

begin
  Result := False;
  try
    LI := TMyPSExec.Create;
    LI.AddSpecialProcImport('', @SpecImportProc, nil);

    if not LI.LoadData(AInput) then
    begin
      LI.Free;
      Exit;
    end;
    AOutput := '';
    WriteTypes;
    WriteVars;
    WriteProcs;
    LI.Free;
  except
    Exit;
  end;
  Result := True;
end;

{ TMyIFPSExec }

//==============================================================================
//
// MyDummyProc
//
//==============================================================================
function MyDummyProc(ACaller: TPSExec; AP: TIFExternalProcRec; AGlobal, AStack: TPSStack): Boolean;
begin
  Result := False;
end;

//==============================================================================
//
// TMyPSExec.ImportProc
//
//==============================================================================
function TMyPSExec.ImportProc(const AName: ShortString;
  AProc: TIFExternalProcRec): Boolean;
begin
  AProc.ProcPtr := MyDummyProc;
  Result := True;
end;

//==============================================================================
//
// SpecImportProc
//
//==============================================================================
function SpecImportProc(Sender: TObject; AP: TIFExternalProcRec): Boolean;
begin
  AP.ProcPtr := MyDummyProc;
  Result := True;
end;

end.

