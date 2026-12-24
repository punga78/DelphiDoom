{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the floating point exceptions of the graphics  }
{  calls                                                                       }
{                                                                              }
{  The drivers, as the original, run with every floating point exception       }
{  masked. On Win32 SetExceptionMask changes the x87 control word only, and    }
{  the drivers compute with SSE: both masks are set and both put back.         }
{  Written for this repository.                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.FloatMask;

{$I DelphiDoom.D3Backend.inc}

{$WARN SYMBOL_PLATFORM OFF}

interface

uses
  System.Math;

type
  /// <summary>
  ///   Every arithmetic exception of the FPU and of SSE is masked from Create to Free, then the two masks of before
  ///   are put back. Make it around the graphics calls only, in a try..finally
  /// </summary>
  TD3FloatMask = class
  strict private
    FSavedMask: TArithmeticExceptionMask;
    FSavedSseMask: TSSEExceptionMask;
  public
    /// <summary>Keeps the two masks and masks every exception</summary>
    constructor Create;
    /// <summary>Puts the two masks back</summary>
    destructor Destroy; override;
  end;

implementation

{ TD3FloatMask }

constructor TD3FloatMask.Create;
var
  LAll: TArithmeticExceptionMask;
  LSseAll: TSSEExceptionMask;
begin
  inherited Create;
  FSavedSseMask := GetSSEExceptionMask;
  FSavedMask := SetExceptionMask(exAllArithmeticExceptions);
  // TSSEException is a distinct type: the set goes by its bits, as in System.Math
  LAll := exAllArithmeticExceptions;
  Byte(LSseAll) := Byte(LAll);
  SetSSEExceptionMask(LSseAll);
end;

destructor TD3FloatMask.Destroy;
begin
  // the SSE mask last: on Win64 SetExceptionMask is the SSE one
  SetExceptionMask(FSavedMask);
  SetSSEExceptionMask(FSavedSseMask);
  inherited Destroy;
end;

end.
