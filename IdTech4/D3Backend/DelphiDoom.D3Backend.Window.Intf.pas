{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the window of the context (contract)           }
{                                                                              }
{  What the commands of the frame ask of the window (GLimp_SwapBuffers).       }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Window.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>The window of the GL context</summary>
  ID3BackendWindow = interface
    ['{5E0B9C27-A143-4D86-9F72-3B6E18D4C5A0}']
    /// <summary>GLimp_SwapBuffers: the back buffer to the screen</summary>
    procedure SwapBuffers;
  end;

implementation

end.
