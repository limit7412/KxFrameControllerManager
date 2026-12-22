# Messages on 27062

[日本語](protocol-27062.md) | English

This is the format of the disconnect request sent to the SteamVR web server inside the headset (`127.0.0.1:27062`) and of the list it returns.
It is an undocumented protocol and may change with SteamVR updates.
The implementation is in `src/frame_link/`.

## Verified version

| Item | Value |
| --- | --- |
| Date verified | 2026-11-09 |
| SteamOS | SteamOS VR 0.4.5 (BUILD 20261022.6150929) |
| What was verified | A single disconnect request to the left controller turned its LED off and removed it from the VR space. It reconnected with a button press |

## Reference

The format takes the OyasumiVR document ([steam-frame-pairing.md](https://github.com/Raphiiko/OyasumiVR/blob/feature/steam-frame-support/docs/agents/steam-frame-pairing.md) on the `feature/steam-frame-support` branch) as the primary source and was checked against the traffic of a real device.
No OyasumiVR code is used; only the procedure written in the document is referenced.

## Connecting

1. Connect to `ws://127.0.0.1:27062/` with `Origin: http://127.0.0.1:27062`. With the same server as the Origin, the web secret is not requested
2. Send the text `steam_connect`
3. Send the binary below

A connection is opened for each request and closed when it is done.
The server is reachable only from localhost, so the process that makes the request runs on the headset.

## Binary layout

A message is the sequence "header length (varint), header, body".
Both the header and the body are in protobuf format, and field1 of the header is the type.
`02 08 2d …` is a header of length 2, `08 2d` (field1 = 45), followed by a body.

| Direction | Type | Bytes | Meaning |
| --- | --- | --- | --- |
| Send | 45 | `02 08 2d 0a 00` | Request for the list. The body is an empty field1 (update) |
| Send | 45 | `02 08 2d 2a 0e 0a 0c` + 12-byte serial | Disconnect request. The serial is in field1 inside field5 (disconnect_controller) of the body |
| Receive | 44 | `02 08 2c` + body | The list. field3 is connected, field4 is paired |
| Receive | 46 | `02 08 2e` + body | Per-controller state. The contents are not understood yet |
| Receive | 33 | `02 08 21` + body | Purpose not understood yet |

In the elements of type 44, field1 is the serial in both cases.
In a connected element (field3), field2 is 1 for left and 2 for right.

Right after a disconnect request, a type 44 message arrived in which the disconnected controller was gone from connected and remained only in paired.
The tool also uses this to confirm the disconnect.

## Serial correspondence

OpenVR's `Prop_SerialNumber_String` with the leading `cv.` removed matched the serial on 27062.

| Hand | OpenVR | 27062 |
| --- | --- | --- |
| Left | `cv.91481bedcdfa` | `91481bedcdfa` |
| Right | `cv.5dd5caddfde0` | `5dd5caddfde0` |

If they do not match after this conversion, the controller is not disconnected.

## What to look at when it breaks

Setting `log_level` to `debug` writes the binary sent and received to the log in hexadecimal.
Where it differs from the table above is what an update changed.
