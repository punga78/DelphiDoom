{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptSystemFunctions                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptSystemFunctions.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

type
  /// <summary>
  ///   The bodies of the functions of the unit SYSTEM: what the PS_* routines of psi_system
  ///   forward to. The functions are the ones that scripts call, with the names of their purpose
  /// </summary>
  IScriptSystemFunctions = interface
    /// <summary>
    /// Gives the number of tics since the level started.
    /// </summary>
    ['{64B1F8D3-0A5E-4E97-B2C8-9D7A3F16E04B}']
    function LevelTime: Integer;
    /// <summary>
    /// Writes text to the console output with no line break.
    /// </summary>
    procedure WriteText(const AText: string);
    /// <summary>
    /// Writes text built from a format and its arguments, with no line break.
    /// </summary>
    procedure WriteFormatted(const AFormat: string; const AArguments: array of const);
    /// <summary>
    /// Writes text followed by CR LF.
    /// </summary>
    procedure WriteLine(const AText: string);
    /// <summary>
    /// Writes formatted text followed by CR LF.
    /// </summary>
    procedure WriteLineFormatted(const AFormat: string; const AArguments: array of const);
    /// <summary>
    /// Writes text to the debug file of the game if there is one.
    /// </summary>
    procedure WriteDebug(const AText: string);
    /// <summary>
    /// Writes formatted text to the debug file of the game.
    /// </summary>
    procedure WriteDebugFormatted(const AFormat: string; const AArguments: array of const);
    /// <summary>Remembers the message: a place where a debugger of the engine can stop</summary>
    procedure BreakPoint(const AMessage: string);
    /// <summary>
    /// Gives the value of the sine table at a fine angle.
    /// </summary>
    /// <param name="AAngle">Fine angle; taken modulo the size of the table.</param>
    function FineSine(const AAngle: Cardinal): Integer;
    /// <summary>
    /// Gives the value of the cosine table at a fine angle.
    /// </summary>
    /// <param name="AAngle">Fine angle; taken modulo the size of the table.</param>
    function FineCosine(const AAngle: Cardinal): Integer;
    /// <summary>
    /// Gives the value of the tangent table at a fine angle.
    /// </summary>
    /// <param name="AAngle">Fine angle; taken modulo the size of the table.</param>
    function FineTangent(const AAngle: Cardinal): Integer;
    /// <summary>
    /// Tangent of an angle in radians.
    /// </summary>
    function TangentOfRadians(const AValue: Extended): Extended;
    /// <summary>
    /// Sine of an angle in degrees (full circle 360).
    /// </summary>
    function SineOfDegrees(const AValue: Extended): Extended;
    /// <summary>
    /// Cosine of an angle in degrees (full circle 360).
    /// </summary>
    function CosineOfDegrees(const AValue: Extended): Extended;
    /// <summary>
    /// Tangent of an angle in degrees (full circle 360).
    /// </summary>
    function TangentOfDegrees(const AValue: Extended): Extended;
    /// <summary>
    /// Formats text; if the format is not valid the application warns and the format itself is
    /// returned.
    /// </summary>
    function FormatText(const AFormat: string; const AArguments: array of const): string;
    /// <summary>
    /// Chooses between two integers.
    /// </summary>
    /// <param name="ACondition">Condition to test.</param>
    /// <param name="ATrue">Value if the condition is true.</param>
    /// <param name="AFalse">Value if it is false.</param>
    function IfInteger(const ACondition: Boolean; const ATrue, AFalse: Int64): Int64;
    /// <summary>
    /// Chooses between two floating point values.
    /// </summary>
    /// <param name="ACondition">Condition to test.</param>
    /// <param name="ATrue">Value if the condition is true.</param>
    /// <param name="AFalse">Value if it is false.</param>
    function IfFloat(const ACondition: Boolean; const ATrue, AFalse: Extended): Extended;
    /// <summary>
    /// Chooses between two strings.
    /// </summary>
    /// <param name="ACondition">Condition to test.</param>
    /// <param name="ATrue">Value if the condition is true.</param>
    /// <param name="AFalse">Value if it is false.</param>
    function IfString(const ACondition: Boolean; const ATrue, AFalse: string): string;
    /// <summary>
    /// Tells whether an integer is odd.
    /// </summary>
    function IsOdd(const AValue: Integer): Boolean;
    /// <summary>
    /// Tells whether an integer is even.
    /// </summary>
    function IsEven(const AValue: Integer): Boolean;
    /// <summary>
    /// Concatenates two integer arrays into a new one.
    /// </summary>
    function MergeIntegerArrays(const AFirst, ASecond: TArray<Integer>): TArray<Integer>;
    /// <summary>
    /// Concatenates two Int64 arrays into a new one.
    /// </summary>
    function MergeInt64Arrays(const AFirst, ASecond: TArray<Int64>): TArray<Int64>;
    /// <summary>
    /// Concatenates two longword arrays into a new one.
    /// </summary>
    function MergeLongWordArrays(const AFirst, ASecond: TArray<Cardinal>): TArray<Cardinal>;
    /// <summary>
    /// Concatenates two single arrays into a new one.
    /// </summary>
    function MergeSingleArrays(const AFirst, ASecond: TArray<Single>): TArray<Single>;
    /// <summary>
    /// Concatenates two double arrays into a new one.
    /// </summary>
    function MergeDoubleArrays(const AFirst, ASecond: TArray<Double>): TArray<Double>;
    /// <summary>
    /// Concatenates two extended arrays into a new one.
    /// </summary>
    function MergeExtendedArrays(const AFirst, ASecond: TArray<Extended>): TArray<Extended>;
    /// <summary>
    /// Tells whether a number is prime. Numbers up to 1 are not prime.
    /// </summary>
    /// <param name="AValue">Number to test.</param>
    function IsPrime(const AValue: Int64): Boolean;
    /// <summary>A number between the two, from the random numbers of the game (one for each call)</summary>
    function RandomRange(const AFirst, ASecond: Integer): Integer;
    /// <summary>
    /// Queues a command line for the console of the game.
    /// </summary>
    procedure ExecuteConsoleCommand(const ACommand: string);
    /// <summary>
    /// Reads a console variable as text.
    /// </summary>
    /// <returns>The text, empty if the variable does not exist.</returns>
    function GetConsoleString(const AName: string): string;
    /// <summary>
    /// Sets a console variable from text.
    /// </summary>
    /// <returns>False if the variable does not exist or is not of that type.</returns>
    function SetConsoleString(const AName, AValue: string): Boolean;
    /// <summary>
    /// Reads a console variable as an integer.
    /// </summary>
    function GetConsoleInteger(const AName: string): Integer;
    /// <summary>
    /// Sets a console variable from an integer.
    /// </summary>
    /// <returns>False if the variable does not exist or is not of that type.</returns>
    function SetConsoleInteger(const AName: string; const AValue: Integer): Boolean;
    /// <summary>
    /// Reads a console variable as a boolean.
    /// </summary>
    function GetConsoleBoolean(const AName: string): Boolean;
    /// <summary>
    /// Sets a console variable from a boolean.
    /// </summary>
    /// <returns>False if the variable does not exist or is not of that type.</returns>
    function SetConsoleBoolean(const AName: string; const AValue: Boolean): Boolean;
    /// <summary>
    /// Gives the text of the last BreakPoint call, a place for a debugger to stop.
    /// </summary>
    function BreakPointMessage: string;
  end;

implementation

end.
