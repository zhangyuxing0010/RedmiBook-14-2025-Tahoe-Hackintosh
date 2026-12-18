DefinitionBlock ("", "SSDT", 2, "ZYX", "WMIFX", 0x00001000)
{
    External (_SB_.PC00.WMID, DeviceObj)
    External (_SB_.PC00.WMID.EVFN, FieldUnitObj)

    Scope (\_SB.PC00.WMID)
    {
        Method (REVF, 0, NotSerialized)
        {
            Return (EVFN)
        }
    }
}
