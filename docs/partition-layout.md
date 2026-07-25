# Find 7 merged-storage partition baseline

This layout was read from the reference Find 7 while booted into TWRP 3.2.1-0.
All inspection commands were read-only. The eMMC exposes 61,071,360 logical
sectors of 512 bytes each (31,268,536,320 bytes total).

| No. | GPT name | Start LBA | End LBA | Exact bytes |
| ---: | --- | ---: | ---: | ---: |
| 1 | modem | 16,384 | 147,455 | 67,108,864 |
| 2 | sbl1 | 147,456 | 148,479 | 524,288 |
| 3 | dbi | 148,480 | 148,543 | 32,768 |
| 4 | DDR | 163,840 | 163,903 | 32,768 |
| 5 | aboot | 180,224 | 182,271 | 1,048,576 |
| 6 | rpm | 182,272 | 183,271 | 512,000 |
| 7 | boot | 196,608 | 229,375 | 16,777,216 |
| 8 | tz | 229,376 | 230,375 | 512,000 |
| 9 | pad | 230,376 | 232,423 | 1,048,576 |
| 10 | modemst1 | 232,424 | 235,495 | 1,572,864 |
| 11 | modemst2 | 235,496 | 238,567 | 1,572,864 |
| 12 | oppodycnvbk | 238,568 | 259,047 | 10,485,760 |
| 13 | oppostanvbk | 259,048 | 279,527 | 10,485,760 |
| 14 | system | 294,912 | 4,276,223 | 2,038,431,744 |
| 15 | persist | 4,276,224 | 4,341,759 | 33,554,432 |
| 16 | cache | 4,341,760 | 5,390,335 | 536,870,912 |
| 17 | recovery | 5,390,336 | 5,439,487 | 25,165,824 |
| 18 | fsg | 5,439,488 | 5,442,559 | 1,572,864 |
| 19 | fsc | 5,455,872 | 5,455,873 | 1,024 |
| 20 | ssd | 5,455,874 | 5,455,889 | 8,192 |
| 21 | misc | 5,455,890 | 5,457,937 | 1,048,576 |
| 22 | LOGO | 5,457,938 | 5,490,705 | 16,777,216 |
| 23 | DRIVER | 5,490,706 | 5,556,241 | 33,554,432 |
| 24 | reserve1 | 5,556,242 | 5,621,777 | 33,554,432 |
| 25 | reserve2 | 5,621,778 | 5,654,545 | 16,777,216 |
| 26 | reserve3 | 5,654,546 | 5,670,929 | 8,388,608 |
| 27 | reserve4 | 5,670,930 | 5,802,001 | 67,108,864 |
| 28 | userdata | 5,816,320 | 59,558,719 | 27,516,108,800 |
| 29 | grow | 59,572,224 | 61,071,326 | 767,540,736 |

The active `by-name` links map `system` to `mmcblk0p14`, `userdata` to
`mmcblk0p28`, and `grow` to `mmcblk0p29`. There is no `sdcard` partition link.
TWRP mounts both `/data` and `/sdcard` from `mmcblk0p28`, confirming that this
device uses emulated internal storage under `/data/media`. Partition 29 is the
small trailing `grow` partition and must not be treated as physical primary
storage.

## GPT health warning

`fdisk` can read the primary GPT and the running kernel exposes all 29
partitions consistently. However, `sgdisk --verify` reports an invalid backup
partition-table CRC and zeroed secondary-header pointers. Do not let a flashing
script rewrite or "repair" the GPT automatically. Back up the primary GPT,
critical boot/modem partitions, and user data before any repartitioning or ROM
installation work.
