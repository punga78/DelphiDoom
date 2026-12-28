{******************************************************************************}
{                                                                              }
{  DelphiDoom: threading library - shared types and exceptions                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Threading.Types;

{$I DelphiDoom.Threading.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   The work given to a worker thread: the same shape the engine always used for its jobs
  ///   (one untyped parameter, an integer result, stdcall)
  /// </summary>
  TWorkerProc = function(AParameter: Pointer): Integer; stdcall;

  /// <summary>A job for a worker: the procedure and its parameter</summary>
  TWorkerJob = record
    Proc: TWorkerProc;
    Parameter: Pointer;
    /// <summary>Makes a job; a nil AProc is a job that is skipped</summary>
    class function Make(AProc: TWorkerProc; AParameter: Pointer): TWorkerJob; static; inline;
  end;

  /// <summary>
  ///   What each thread of an iteration receives (the layout is the one the engine always
  ///   used: the jobs cast the pointer to it)
  /// </summary>
  TWorkerIterator = record
    /// <summary>The index of the thread, from 0</summary>
    Index: Integer;
    /// <summary>How many threads share the iteration</summary>
    Count: Integer;
    /// <summary>The pointer the caller gave to Iterate</summary>
    Data: Pointer;
  end;
  PWorkerIterator = ^TWorkerIterator;

  /// <summary>A background task: a procedure with no parameters</summary>
  TWorkerTaskProc = procedure;

  /// <summary>Base class of the errors of the threading library</summary>
  EThreadingException = class(Exception);

  /// <summary>
  ///   A job raised an exception on the worker thread: it is reported to whoever waits for the
  ///   job, with the class and the message of the original exception
  /// </summary>
  EWorkerJobException = class(EThreadingException)
  strict private
    FOriginalClassName: string;
    FOriginalMessage: string;
    FJobProc: Pointer;
    FJobParameter: Pointer;
  public
    /// <summary>
    /// Creates the exception from the class name and the message of the exception the job raised.
    /// </summary>
    constructor Create(const AOriginalClassName, AOriginalMessage: string); overload;
    /// <summary>
    /// Creates the exception and names the job that raised: the address of its procedure and its parameter
    /// go in the message, so that the map file of the program tells which job failed (issue #239).
    /// </summary>
    constructor Create(const AOriginalClassName, AOriginalMessage: string; AJobProc, AJobParameter: Pointer); overload;
    /// <summary>The class name of the exception raised by the job</summary>
    property OriginalClassName: string read FOriginalClassName;
    /// <summary>The message of the exception raised by the job</summary>
    property OriginalMessage: string read FOriginalMessage;
    /// <summary>The address of the procedure of the job that raised, or nil if not known</summary>
    property JobProc: Pointer read FJobProc;
    /// <summary>The parameter of the job that raised, or nil if not known</summary>
    property JobParameter: Pointer read FJobParameter;
  end;

implementation

const
  SJobFailed = 'A worker job raised %s: %s';
  SJobFailedAt = 'A worker job (procedure %p, parameter %p) raised %s: %s';

{ TWorkerJob }

class function TWorkerJob.Make(AProc: TWorkerProc; AParameter: Pointer): TWorkerJob;
begin
  Result.Proc := AProc;
  Result.Parameter := AParameter;
end;

{ EWorkerJobException }

constructor EWorkerJobException.Create(const AOriginalClassName, AOriginalMessage: string);
begin
  inherited CreateFmt(SJobFailed, [AOriginalClassName, AOriginalMessage]);
  FOriginalClassName := AOriginalClassName;
  FOriginalMessage := AOriginalMessage;
end;

constructor EWorkerJobException.Create(const AOriginalClassName, AOriginalMessage: string;
  AJobProc, AJobParameter: Pointer);
begin
  inherited CreateFmt(SJobFailedAt, [AJobProc, AJobParameter, AOriginalClassName, AOriginalMessage]);
  FOriginalClassName := AOriginalClassName;
  FOriginalMessage := AOriginalMessage;
  FJobProc := AJobProc;
  FJobParameter := AJobParameter;
end;

end.
