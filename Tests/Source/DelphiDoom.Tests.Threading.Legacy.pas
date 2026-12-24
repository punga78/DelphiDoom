{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the threading library - the old mt_utils               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Threading.Legacy;

// A faithful copy of the bodies of IdTech1\Base\mt_utils.pas of master cb5a45e3 (MT_ZeroMemory,
// MT_memset, MT_memseti, MT_memcpy, some of the MT_Execute overloads, MT_Execute4/6,
// MT_Iterate and the tasks): the globals are fields, the pools and the primitives are given,
// and I_Error is a call that raises. Only what the parity tests compare is copied.

interface

uses
  System.Classes, DelphiDoom.Threading.Intf,
  DelphiDoom.Threading.WorkerMemoryOps.Intf, DelphiDoom.Threading.WorkerMessages.Intf, DelphiDoom.Threading.Types;

const
  LEGACY_MAXGPTHREADS = 16;
  LEGACY_NUMEXECTHREADS = 64;
  LEGACY_NUMTASKTHREADS = 8;

type
  TLegacyIterator = record
    idx: Integer;
    numidxs: Integer;
    data: Pointer;
  end;
  PLegacyIterator = ^TLegacyIterator;

  TLegacyTaskInfo = record
    id: Integer;
    proc: TWorkerTaskProc;
  end;
  PLegacyTaskInfo = ^TLegacyTaskInfo;

  TLegacyThreads = class
  strict private
    FOps: IWorkerMemoryOps;
    FMessages: IWorkerMessages;
    FNumGpThreads: Integer;
    FGpThreads: IWorkerPool;
    FExecThreads: IWorkerPool;
    FTaskThreads: IWorkerPool;
    FInitialized: Boolean;
    FExecuteFetched: Boolean;
    FCpus: Integer;
    FTasks: array[0..LEGACY_NUMTASKTHREADS - 1] of TLegacyTaskInfo;
  public
    constructor Create(const AGpThreads, AExecThreads, ATaskThreads: IWorkerPool;
      const AOps: IWorkerMemoryOps; const AMessages: IWorkerMessages; ACpus: Integer;
      AInitialized: Boolean);
    procedure MT_ZeroMemory(const ADest0: Pointer; const ACount0: Integer; AThreadsuse: Integer = 0);
    procedure MT_memset(const ADest0: Pointer; const AVal: Integer; const ACount0: Integer; AThreadsuse: Integer = 0);
    procedure MT_memseti(const ADest0: Pointer; const AVal: Integer; const ACount0: Integer; AThreadsuse: Integer = 0);
    procedure MT_memcpy(const ADest0: Pointer; const ASrc0: Pointer; const ACount0: Integer; AThreadsuse: Integer = 0);
    procedure MT_Execute2(const AFunc1: TWorkerProc; const AParms1: Pointer;
      const AFunc2: TWorkerProc; const AParms2: Pointer);
    procedure MT_Execute4(const AFunc1: TWorkerProc; const AParms1: Pointer;
      const AFunc2: TWorkerProc; const AParms2: Pointer;
      const AFunc3: TWorkerProc; const AParms3: Pointer;
      const AFunc4: TWorkerProc; const AParms4: Pointer);
    procedure MT_Execute4Fixed(const AFunc1: TWorkerProc; const AParms1: Pointer;
      const AFunc2: TWorkerProc; const AParms2: Pointer;
      const AFunc3: TWorkerProc; const AParms3: Pointer;
      const AFunc4: TWorkerProc; const AParms4: Pointer);
    procedure MT_Execute6Fixed(const AFunc1: TWorkerProc; const AParms1: Pointer;
      const AFunc2: TWorkerProc; const AParms2: Pointer;
      const AFunc3: TWorkerProc; const AParms3: Pointer;
      const AFunc4: TWorkerProc; const AParms4: Pointer;
      const AFunc5: TWorkerProc; const AParms5: Pointer;
      const AFunc6: TWorkerProc; const AParms6: Pointer);
    procedure MT_Iterate(const AFunc: TWorkerProc; const AData: Pointer; const ANthreads: Integer = 0);
    function MT_ScheduleTask(const AProc: TWorkerTaskProc): Integer;
    procedure MT_ExecutePendingTask(const AId: Integer);
    procedure MT_WaitTask(const AId: Integer);
    procedure MT_WaitTasks;
  end;

implementation

type
  zmparams_t = record
    dest: Pointer;
    size: Integer;
  end;
  zmparams_p = ^zmparams_t;
  zmparams_a = array[0..LEGACY_MAXGPTHREADS - 1] of zmparams_t;

  msparams_t = record
    dest: Pointer;
    value: Integer;
    size: Integer;
  end;
  msparams_p = ^msparams_t;
  msparams_a = array[0..LEGACY_MAXGPTHREADS - 1] of msparams_t;

  mcparams_t = record
    dest: Pointer;
    src: Pointer;
    size: Integer;
  end;
  mcparams_p = ^mcparams_t;
  mcparams_a = array[0..LEGACY_MAXGPTHREADS - 1] of mcparams_t;

var
  GOps: IWorkerMemoryOps;

function MT_ZeroMemory_thr(AP: Pointer): Integer; stdcall;
begin
  GOps.Zero(zmparams_p(AP).dest, zmparams_p(AP).size);
  Result := 1;
end;

function MT_memset_thr(AP: Pointer): Integer; stdcall;
begin
  GOps.Fill(msparams_p(AP).dest, msparams_p(AP).value, msparams_p(AP).size);
  Result := 1;
end;

function MT_memseti_thr(AP: Pointer): Integer; stdcall;
begin
  GOps.FillInteger(msparams_p(AP).dest, msparams_p(AP).value, msparams_p(AP).size);
  Result := 1;
end;

function MT_memcpy_thr(AP: Pointer): Integer; stdcall;
begin
  GOps.Copy(mcparams_p(AP).dest, mcparams_p(AP).src, mcparams_p(AP).size);
  Result := 1;
end;

function _execute_task(AP: Pointer): Integer; stdcall;
var
  LPt: PLegacyTaskInfo;
begin
  LPt := AP;
  LPt.proc;
  Result := LPt.id;
  LPt.id := -1;
  LPt.proc := nil;
end;

{ TLegacyThreads }

constructor TLegacyThreads.Create(const AGpThreads, AExecThreads, ATaskThreads: IWorkerPool;
  const AOps: IWorkerMemoryOps; const AMessages: IWorkerMessages; ACpus: Integer;
  AInitialized: Boolean);
begin
  inherited Create;
  FGpThreads := AGpThreads;
  FExecThreads := AExecThreads;
  FTaskThreads := ATaskThreads;
  FOps := AOps;
  GOps := AOps;
  FMessages := AMessages;
  FNumGpThreads := AGpThreads.Count;
  FCpus := ACpus;
  FInitialized := AInitialized;
end;

procedure TLegacyThreads.MT_ZeroMemory(const ADest0: Pointer; const ACount0: Integer; AThreadsuse: Integer);
var
  LParms: zmparams_a;
  LSz: Integer;
  LDst: Pointer;
  LI: Integer;
begin
  if (FNumGpThreads < 2) or (ACount0 < 1024) or not FInitialized then
  begin
    FOps.Zero(ADest0, ACount0);
    Exit;
  end;

  if AThreadsuse < 2 then
  begin
    AThreadsuse := ACount0 div 1024;
    if AThreadsuse < 2 then
      AThreadsuse := 2;
  end;

  if AThreadsuse > FNumGpThreads then
    AThreadsuse := FNumGpThreads;

  LSz := (ACount0 div AThreadsuse) and not 7;
  LDst := ADest0;
  for LI := 0 to AThreadsuse - 1 do
  begin
    if LI = AThreadsuse - 1 then
      FOps.Zero(LDst, ACount0 - LI * LSz)
    else
    begin
      LParms[LI].dest := LDst;
      LParms[LI].size := LSz;
      FGpThreads[LI].Submit(MT_ZeroMemory_thr, @LParms[LI]);
      LDst := Pointer(Integer(LDst) + LSz);
    end;
  end;
  for LI := 0 to AThreadsuse - 2 do
    FGpThreads[LI].Wait;
end;

procedure TLegacyThreads.MT_memset(const ADest0: Pointer; const AVal: Integer; const ACount0: Integer;
  AThreadsuse: Integer);
var
  LParms: msparams_a;
  LSz: Integer;
  LDst: Pointer;
  LI: Integer;
begin
  if (FNumGpThreads < 2) or (ACount0 < 1024) or not FInitialized then
  begin
    FOps.Fill(ADest0, AVal, ACount0);
    Exit;
  end;

  if AThreadsuse < 2 then
  begin
    AThreadsuse := ACount0 div 1024;
    if AThreadsuse < 2 then
      AThreadsuse := 2;
  end;

  if AThreadsuse > FNumGpThreads then
    AThreadsuse := FNumGpThreads;

  LSz := (ACount0 div AThreadsuse) and not 7;
  LDst := ADest0;
  for LI := 0 to AThreadsuse - 1 do
  begin
    if LI = AThreadsuse - 1 then
      FOps.Fill(LDst, AVal, ACount0 - LI * LSz)
    else
    begin
      LParms[LI].dest := LDst;
      LParms[LI].value := AVal;
      LParms[LI].size := LSz;
      FGpThreads[LI].Submit(MT_memset_thr, @LParms[LI]);
      LDst := Pointer(Integer(LDst) + LSz);
    end;
  end;
  for LI := 0 to AThreadsuse - 2 do
    FGpThreads[LI].Wait;
end;

procedure TLegacyThreads.MT_memseti(const ADest0: Pointer; const AVal: Integer; const ACount0: Integer;
  AThreadsuse: Integer);
var
  LParms: msparams_a;
  LSz, LSz4: Integer;
  LDst: Pointer;
  LI: Integer;
begin
  if (FNumGpThreads < 2) or (ACount0 < 1024) or not FInitialized then
  begin
    FOps.FillInteger(ADest0, AVal, ACount0);
    Exit;
  end;

  if AThreadsuse < 2 then
  begin
    AThreadsuse := ACount0 div 1024;
    if AThreadsuse < 2 then
      AThreadsuse := 2;
  end;

  if AThreadsuse > FNumGpThreads then
    AThreadsuse := FNumGpThreads;

  LSz := (ACount0 div AThreadsuse) and not 7;
  LSz4 := LSz * 4;
  LDst := ADest0;
  for LI := 0 to AThreadsuse - 1 do
  begin
    if LI = AThreadsuse - 1 then
      FOps.FillInteger(LDst, AVal, ACount0 - LI * LSz)
    else
    begin
      LParms[LI].dest := LDst;
      LParms[LI].value := AVal;
      LParms[LI].size := LSz;
      FGpThreads[LI].Submit(MT_memseti_thr, @LParms[LI]);
      LDst := Pointer(Integer(LDst) + LSz4);
    end;
  end;
  for LI := 0 to AThreadsuse - 2 do
    FGpThreads[LI].Wait;
end;

procedure TLegacyThreads.MT_memcpy(const ADest0: Pointer; const ASrc0: Pointer; const ACount0: Integer;
  AThreadsuse: Integer);
var
  LParms: mcparams_a;
  LSz: Integer;
  LDst, LSrc: Pointer;
  LI: Integer;
begin
  if (FNumGpThreads < 2) or (ACount0 < 1024) or not FInitialized then
  begin
    FOps.Copy(ADest0, ASrc0, ACount0);
    Exit;
  end;

  if AThreadsuse < 2 then
  begin
    AThreadsuse := ACount0 div 1024;
    if AThreadsuse < 2 then
      AThreadsuse := 2;
  end;

  if AThreadsuse > FNumGpThreads then
    AThreadsuse := FNumGpThreads;

  LSz := (ACount0 div AThreadsuse) and not 7;
  LDst := ADest0;
  LSrc := ASrc0;
  for LI := 0 to AThreadsuse - 1 do
  begin
    if LI = AThreadsuse - 1 then
      FOps.Copy(LDst, LSrc, ACount0 - LI * LSz)
    else
    begin
      LParms[LI].dest := LDst;
      LParms[LI].src := LSrc;
      LParms[LI].size := LSz;
      FGpThreads[LI].Submit(MT_memcpy_thr, @LParms[LI]);
      LDst := Pointer(Integer(LDst) + LSz);
      LSrc := Pointer(Integer(LSrc) + LSz);
    end;
  end;
  for LI := 0 to AThreadsuse - 2 do
    FGpThreads[LI].Wait;
end;

procedure TLegacyThreads.MT_Execute2(const AFunc1: TWorkerProc; const AParms1: Pointer;
  const AFunc2: TWorkerProc; const AParms2: Pointer);
begin
  if FExecuteFetched then
    FMessages.Error('MT_Execute(): Invalid recoursive call.'#13#10);

  FExecuteFetched := True;

  if Assigned(AFunc2) then
  begin
    FExecThreads[0].Submit(AFunc2, AParms2);
    if not Assigned(AFunc1) then
      FMessages.Warning('MT_Execute(): Called with null application thread function.'#13#10)
    else
      AFunc1(AParms1);
    FExecThreads[0].Wait;
  end
  else if not Assigned(AFunc1) then
    FMessages.Warning('MT_Execute(): Called with null application thread function.'#13#10)
  else
    AFunc1(AParms1);

  FExecuteFetched := False;
end;

procedure TLegacyThreads.MT_Execute4(const AFunc1: TWorkerProc; const AParms1: Pointer;
  const AFunc2: TWorkerProc; const AParms2: Pointer;
  const AFunc3: TWorkerProc; const AParms3: Pointer;
  const AFunc4: TWorkerProc; const AParms4: Pointer);
var
  LNt: Integer;
  LI: Integer;
begin
  if FExecuteFetched then
    FMessages.Error('MT_Execute(): Invalid recoursive call.'#13#10);

  FExecuteFetched := True;

  LNt := 0;
  if Assigned(AFunc2) then
  begin
    FExecThreads[LNt].Submit(AFunc2, AParms2);
    Inc(LNt);
  end;
  if Assigned(AFunc3) then
  begin
    FExecThreads[LNt].Submit(AFunc3, AParms3);
    Inc(LNt);
  end;
  if Assigned(AFunc4) then
  begin
    FExecThreads[LNt].Submit(AFunc4, AParms4);
    Inc(LNt);
  end;
  if not Assigned(AFunc1) then
    FMessages.Warning('MT_Execute(): Called with null application thread function.'#13#10)
  else
    AFunc1(AParms1);
  for LI := 0 to LNt - 1 do
    FExecThreads[LI].Wait;
  FExecuteFetched := False;
end;

procedure TLegacyThreads.MT_Execute4Fixed(const AFunc1: TWorkerProc; const AParms1: Pointer;
  const AFunc2: TWorkerProc; const AParms2: Pointer;
  const AFunc3: TWorkerProc; const AParms3: Pointer;
  const AFunc4: TWorkerProc; const AParms4: Pointer);
begin
  if FExecuteFetched then
    FMessages.Error('MT_Execute(): Invalid recoursive call.'#13#10);

  FExecuteFetched := True;

  FExecThreads[0].Submit(AFunc2, AParms2);
  FExecThreads[1].Submit(AFunc3, AParms3);
  FExecThreads[2].Submit(AFunc4, AParms4);
  AFunc1(AParms1);

  FExecThreads[0].Wait;
  FExecThreads[1].Wait;
  FExecThreads[2].Wait;

  FExecuteFetched := False;
end;

procedure TLegacyThreads.MT_Execute6Fixed(const AFunc1: TWorkerProc; const AParms1: Pointer;
  const AFunc2: TWorkerProc; const AParms2: Pointer;
  const AFunc3: TWorkerProc; const AParms3: Pointer;
  const AFunc4: TWorkerProc; const AParms4: Pointer;
  const AFunc5: TWorkerProc; const AParms5: Pointer;
  const AFunc6: TWorkerProc; const AParms6: Pointer);
begin
  if FExecuteFetched then
    FMessages.Error('MT_Execute(): Invalid recoursive call.'#13#10);

  FExecuteFetched := True;

  FExecThreads[0].Submit(AFunc2, AParms2);
  FExecThreads[1].Submit(AFunc3, AParms3);
  FExecThreads[2].Submit(AFunc4, AParms4);
  FExecThreads[3].Submit(AFunc5, AParms5);
  FExecThreads[4].Submit(AFunc6, AParms6);
  AFunc1(AParms1);
  FExecThreads[0].Wait;
  FExecThreads[1].Wait;
  FExecThreads[2].Wait;
  FExecThreads[3].Wait;
  FExecThreads[4].Wait;
  FExecThreads[5].Wait;
  FExecThreads[6].Wait;
  FExecThreads[7].Wait;
  FExecThreads[8].Wait;
  FExecThreads[9].Wait;
  FExecThreads[10].Wait;
  FExecThreads[11].Wait;
  FExecThreads[12].Wait;
  FExecThreads[13].Wait;
  FExecThreads[14].Wait;

  FExecuteFetched := False;
end;

procedure TLegacyThreads.MT_Iterate(const AFunc: TWorkerProc; const AData: Pointer; const ANthreads: Integer);
var
  LParms: array[0..LEGACY_NUMEXECTHREADS] of TLegacyIterator;
  LI, LNt: Integer;
begin
  if FExecuteFetched then
    FMessages.Error('MT_Iterate(): Invalid recoursive call.'#13#10);

  FExecuteFetched := True;

  if ANthreads > 0 then
    LNt := ANthreads
  else
    LNt := FCpus;
  if LNt < 2 then
    LNt := 2
  else if LNt > LEGACY_NUMEXECTHREADS + 1 then
    LNt := LEGACY_NUMEXECTHREADS + 1;

  for LI := 0 to LNt - 2 do
  begin
    LParms[LI].idx := LI;
    LParms[LI].numidxs := LNt;
    LParms[LI].data := AData;
    FExecThreads[LI].Submit(AFunc, @LParms[LI]);
  end;
  LParms[LNt - 1].idx := LNt - 1;
  LParms[LNt - 1].numidxs := LNt;
  LParms[LNt - 1].data := AData;
  AFunc(@LParms[LNt - 1]);

  for LI := 0 to LNt - 2 do
    FExecThreads[LI].Wait;

  FExecuteFetched := False;
end;

function TLegacyThreads.MT_ScheduleTask(const AProc: TWorkerTaskProc): Integer;
var
  LI: Integer;
begin
  for LI := 0 to LEGACY_NUMTASKTHREADS - 1 do
    if not Assigned(FTasks[LI].proc) then
    begin
      FTasks[LI].id := LI;
      FTasks[LI].proc := AProc;
      Result := LI;
      Exit;
    end;
  AProc;
  Result := -1;
end;

procedure TLegacyThreads.MT_ExecutePendingTask(const AId: Integer);
begin
  if Assigned(FTasks[AId].proc) then
    FTaskThreads[AId].Submit(_execute_task, @FTasks[AId]);
end;

procedure TLegacyThreads.MT_WaitTask(const AId: Integer);
begin
  if (AId < 0) or (AId >= LEGACY_NUMTASKTHREADS) then
    Exit;
  if Assigned(FTasks[AId].proc) then
    FTaskThreads[AId].Wait;
end;

procedure TLegacyThreads.MT_WaitTasks;
var
  LI: Integer;
begin
  for LI := 0 to LEGACY_NUMTASKTHREADS - 1 do
    if Assigned(FTasks[LI].proc) then
      FTaskThreads[LI].Wait;
end;

end.
