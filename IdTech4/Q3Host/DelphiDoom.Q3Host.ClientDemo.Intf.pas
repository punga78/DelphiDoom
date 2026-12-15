{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - demos of the client, contracts         }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cl_main.c.      }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientDemo.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.ServerMessageParser;

type
  /// <summary>
  ///   The recording of a demo (clc.demorecording): the network of the client gives it every message it has
  ///   parsed, and asks it whether a snapshot without delta is still wanted
  /// </summary>
  IQ3ClientDemoRecorder = interface
    ['{8A3C51D2-6E47-4F0B-9B28-D4C7A1E35F69}']
    /// <summary>clc.demorecording</summary>
    function IsRecording: Boolean;
    /// <summary>clc.demowaiting: recording, and no snapshot without delta has come yet</summary>
    function IsWaiting: Boolean;
    /// <summary>
    ///   The part of CL_Record_f that writes: the file is opened and gets the gamestate of this moment, made of
    ///   the state of the client and the baselines of AParser, with the number before AServerMessageSequence.
    ///   False when the file cannot be opened
    /// </summary>
    function Start(const AFileName: string; const AParser: TQ3ServerMessageParser;
      AServerMessageSequence: Integer): Boolean;
    /// <summary>CL_StopRecord_f: the end marker and the file is closed; nothing when not recording</summary>
    procedure Stop;
    /// <summary>
    ///   After CL_ParseServerMessage: AUncompressed says the message had a snapshot without delta, from which the
    ///   messages are written
    /// </summary>
    procedure MessageReceived(ASequence: Integer; const AData: TBytes; AUncompressed: Boolean);
  end;

  /// <summary>A demo being played (clc.demoplaying): the messages of a file instead of the ones of a server</summary>
  // stile-ok: S05 i due contratti delle demo, registrazione e riproduzione, vanno insieme
  IQ3ClientDemoPlayback = interface
    ['{2F9B7E14-C3A8-4D65-8E0F-5B16D2A947C3}']
    /// <summary>The messages up to the gamestate are read; False when the file ends before one</summary>
    function Start: Boolean;
    /// <summary>cls.realtime += msec</summary>
    procedure AddRealTime(AMilliseconds: Integer);
    /// <summary>CL_SetCGameTime of a demo: the messages the time of this frame needs are read</summary>
    procedure Frame;
    /// <summary>The end of the file was reached (or its time went back)</summary>
    function IsFinished: Boolean;
    /// <summary>The file stops in the middle of a message</summary>
    function IsTruncated: Boolean;
    /// <summary>cl.snap.serverTime &lt; cl.oldFrameServerTime, the ERR_DROP of the C</summary>
    function TimeWentBack: Boolean;
    /// <summary>clc.serverMessageSequence: the number of the last message read</summary>
    function ServerMessageSequence: Integer;
    /// <summary>clc.timeDemoFrames</summary>
    function TimedemoFrames: Integer;
    /// <summary>The milliseconds since the first frame of the timedemo (0 before it)</summary>
    function TimedemoMilliseconds: Integer;
  end;

implementation

end.
