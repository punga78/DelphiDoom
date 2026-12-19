{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the backend (contract)            }
{                                                                              }
{  The renderer cvars that the backend reads while it draws, as a small        }
{  contract instead of global cvars. Written for the repository.               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Settings.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>
  ///   The cvars of the backend. They are read at every call, as the original reads the idCVar: a change applies to
  ///   the next call
  /// </summary>
  ID3BackendSettings = interface
    ['{9D3F6B21-58A4-4C07-B1E9-2A7C40D85E36}']
    /// <summary>
    ///   r_useStateCaching (default true): GL_State sets only the bits that changed since its last call
    /// </summary>
    function UseStateCaching: Boolean;
    /// <summary>r_useScissor (default true): the scissor clips the portals and the lights</summary>
    function UseScissor: Boolean;
    /// <summary>Sets r_useStateCaching</summary>
    procedure SetUseStateCaching(const AValue: Boolean);
    /// <summary>Sets r_useScissor</summary>
    procedure SetUseScissor(const AValue: Boolean);
  end;

implementation

end.
