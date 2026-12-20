import CoreGraphics

// Pad geometry for the on-screen drumKAT EZ layout, measured and simplified
// to a compact set of contour points. Do not hand-edit.
enum KAT {
    static let design = CGSize(width: 948.0, height: 720)
    static let chassis = CGRect(x: 0, y: 0, width: 948.0, height: 661.8)
    static let lcd = CGRect(x: 394.8, y: 38.4, width: 160.2, height: 86.0)

    /// index 0 == pad "1" ... index 9 == pad "0" (the EZ numbers its tenth pad 0)
    static let pads: [[CGPoint]] = [
        [
            CGPoint(x: 451.98, y: 394.42), CGPoint(x: 458.63, y: 394.29), CGPoint(x: 461.56, y: 395.02), CGPoint(x: 463.85, y: 396.39),
            CGPoint(x: 465.82, y: 399.92), CGPoint(x: 466.65, y: 406.41), CGPoint(x: 466.68, y: 536.37), CGPoint(x: 467.59, y: 551.93),
            CGPoint(x: 467.59, y: 616.01), CGPoint(x: 467.03, y: 620.94), CGPoint(x: 465.55, y: 624.03), CGPoint(x: 462.72, y: 625.78),
            CGPoint(x: 457.06, y: 626.54), CGPoint(x: 252.01, y: 626.54), CGPoint(x: 247.08, y: 625.97), CGPoint(x: 243.99, y: 624.49),
            CGPoint(x: 242.24, y: 621.66), CGPoint(x: 241.48, y: 616.01), CGPoint(x: 243.47, y: 594.2), CGPoint(x: 246.09, y: 579.42),
            CGPoint(x: 248.51, y: 569.03), CGPoint(x: 251.77, y: 557.64), CGPoint(x: 256.43, y: 543.99), CGPoint(x: 263.29, y: 527.97),
            CGPoint(x: 273.74, y: 508.21), CGPoint(x: 286.8, y: 488.31), CGPoint(x: 299.15, y: 473.2), CGPoint(x: 311.51, y: 459.93),
            CGPoint(x: 333.19, y: 441.33), CGPoint(x: 349.34, y: 430.02), CGPoint(x: 366.28, y: 420.41), CGPoint(x: 377.88, y: 414.62),
            CGPoint(x: 391.29, y: 408.8), CGPoint(x: 409.09, y: 402.8), CGPoint(x: 428.88, y: 397.87),
        ],
        [
            CGPoint(x: 486.92, y: 394.48), CGPoint(x: 492.01, y: 393.91), CGPoint(x: 501.38, y: 394.56), CGPoint(x: 517.43, y: 396.82),
            CGPoint(x: 528.87, y: 399.11), CGPoint(x: 550.22, y: 405.22), CGPoint(x: 572.0, y: 413.65), CGPoint(x: 594.32, y: 425.2),
            CGPoint(x: 612.23, y: 436.59), CGPoint(x: 625.72, y: 446.9), CGPoint(x: 638.32, y: 458.1), CGPoint(x: 648.85, y: 468.63),
            CGPoint(x: 663.03, y: 485.56), CGPoint(x: 676.07, y: 504.57), CGPoint(x: 683.79, y: 517.9), CGPoint(x: 688.67, y: 527.67),
            CGPoint(x: 695.34, y: 542.96), CGPoint(x: 699.89, y: 555.81), CGPoint(x: 703.02, y: 566.42), CGPoint(x: 707.27, y: 585.96),
            CGPoint(x: 709.59, y: 602.87), CGPoint(x: 710.48, y: 616.63), CGPoint(x: 710.1, y: 621.91), CGPoint(x: 708.59, y: 624.49),
            CGPoint(x: 705.49, y: 625.97), CGPoint(x: 700.57, y: 626.54), CGPoint(x: 494.6, y: 626.54), CGPoint(x: 488.94, y: 625.78),
            CGPoint(x: 486.12, y: 624.03), CGPoint(x: 484.82, y: 621.66), CGPoint(x: 484.1, y: 616.9), CGPoint(x: 484.07, y: 588.55),
            CGPoint(x: 483.15, y: 572.99), CGPoint(x: 483.15, y: 442.08), CGPoint(x: 482.24, y: 426.52), CGPoint(x: 482.24, y: 404.55),
            CGPoint(x: 482.64, y: 400.37), CGPoint(x: 483.72, y: 396.93), CGPoint(x: 484.77, y: 395.55),
        ],
        [
            CGPoint(x: 150.8, y: 320.49), CGPoint(x: 153.36, y: 320.89), CGPoint(x: 155.89, y: 322.62), CGPoint(x: 223.63, y: 390.36),
            CGPoint(x: 231.87, y: 397.68), CGPoint(x: 287.25, y: 453.06), CGPoint(x: 289.03, y: 455.97), CGPoint(x: 288.82, y: 459.53),
            CGPoint(x: 273.17, y: 479.26), CGPoint(x: 261.78, y: 496.25), CGPoint(x: 254.14, y: 509.66), CGPoint(x: 249.56, y: 518.81),
            CGPoint(x: 242.59, y: 534.73), CGPoint(x: 236.96, y: 550.15), CGPoint(x: 231.17, y: 570.91), CGPoint(x: 228.72, y: 583.11),
            CGPoint(x: 226.46, y: 599.16), CGPoint(x: 224.74, y: 619.4), CGPoint(x: 223.71, y: 622.96), CGPoint(x: 221.99, y: 624.89),
            CGPoint(x: 219.4, y: 625.97), CGPoint(x: 214.48, y: 626.54), CGPoint(x: 44.21, y: 626.54), CGPoint(x: 37.88, y: 625.54),
            CGPoint(x: 35.32, y: 623.52), CGPoint(x: 34.09, y: 620.18), CGPoint(x: 33.68, y: 603.19), CGPoint(x: 35.16, y: 580.87),
            CGPoint(x: 38.42, y: 553.92), CGPoint(x: 41.95, y: 533.65), CGPoint(x: 48.03, y: 506.78), CGPoint(x: 55.71, y: 480.58),
            CGPoint(x: 60.53, y: 466.18), CGPoint(x: 69.95, y: 442.65), CGPoint(x: 79.29, y: 422.69), CGPoint(x: 91.41, y: 400.02),
            CGPoint(x: 99.89, y: 385.62), CGPoint(x: 109.9, y: 370.0), CGPoint(x: 125.74, y: 348.3), CGPoint(x: 138.79, y: 332.07),
            CGPoint(x: 146.92, y: 322.81), CGPoint(x: 148.84, y: 321.22),
        ],
        [
            CGPoint(x: 451.98, y: 177.47), CGPoint(x: 457.74, y: 177.36), CGPoint(x: 461.83, y: 178.71), CGPoint(x: 463.85, y: 181.26),
            CGPoint(x: 464.82, y: 186.7), CGPoint(x: 464.85, y: 245.26), CGPoint(x: 465.76, y: 260.83), CGPoint(x: 465.76, y: 367.01),
            CGPoint(x: 464.76, y: 373.34), CGPoint(x: 463.71, y: 375.04), CGPoint(x: 461.56, y: 376.55), CGPoint(x: 457.12, y: 377.6),
            CGPoint(x: 434.18, y: 380.29), CGPoint(x: 417.46, y: 383.71), CGPoint(x: 396.86, y: 389.66), CGPoint(x: 378.96, y: 396.47),
            CGPoint(x: 357.12, y: 406.67), CGPoint(x: 343.66, y: 414.27), CGPoint(x: 325.7, y: 426.52), CGPoint(x: 314.9, y: 434.94),
            CGPoint(x: 306.67, y: 442.21), CGPoint(x: 304.73, y: 443.18), CGPoint(x: 302.36, y: 443.24), CGPoint(x: 300.07, y: 442.03),
            CGPoint(x: 285.88, y: 428.81), CGPoint(x: 221.8, y: 364.73), CGPoint(x: 213.56, y: 357.4), CGPoint(x: 166.42, y: 310.26),
            CGPoint(x: 165.13, y: 308.43), CGPoint(x: 164.72, y: 306.14), CGPoint(x: 165.66, y: 303.85), CGPoint(x: 174.2, y: 295.15),
            CGPoint(x: 194.18, y: 277.6), CGPoint(x: 215.9, y: 260.88), CGPoint(x: 239.38, y: 244.99), CGPoint(x: 261.16, y: 231.99),
            CGPoint(x: 276.62, y: 223.64), CGPoint(x: 296.57, y: 214.3), CGPoint(x: 320.05, y: 204.82), CGPoint(x: 341.88, y: 197.37),
            CGPoint(x: 361.65, y: 191.5), CGPoint(x: 377.13, y: 187.75), CGPoint(x: 392.26, y: 184.58), CGPoint(x: 414.31, y: 181.0),
            CGPoint(x: 434.74, y: 178.55),
        ],
        [
            CGPoint(x: 485.52, y: 178.06), CGPoint(x: 490.88, y: 177.17), CGPoint(x: 514.04, y: 178.68), CGPoint(x: 540.15, y: 181.86),
            CGPoint(x: 560.37, y: 185.44), CGPoint(x: 589.15, y: 192.36), CGPoint(x: 606.12, y: 197.37), CGPoint(x: 625.21, y: 203.91),
            CGPoint(x: 646.85, y: 212.47), CGPoint(x: 661.37, y: 219.01), CGPoint(x: 686.78, y: 232.04), CGPoint(x: 705.76, y: 243.27),
            CGPoint(x: 729.46, y: 258.94), CGPoint(x: 751.18, y: 275.66), CGPoint(x: 776.55, y: 297.9), CGPoint(x: 781.15, y: 303.04),
            CGPoint(x: 781.69, y: 304.98), CGPoint(x: 781.37, y: 306.92), CGPoint(x: 779.75, y: 309.34), CGPoint(x: 766.94, y: 322.16),
            CGPoint(x: 759.56, y: 330.34), CGPoint(x: 689.12, y: 400.89), CGPoint(x: 677.22, y: 413.7), CGPoint(x: 651.13, y: 439.79),
            CGPoint(x: 648.23, y: 441.57), CGPoint(x: 645.7, y: 441.68), CGPoint(x: 643.65, y: 440.81), CGPoint(x: 622.3, y: 423.77),
            CGPoint(x: 601.65, y: 410.55), CGPoint(x: 581.1, y: 399.97), CGPoint(x: 567.59, y: 394.26), CGPoint(x: 554.91, y: 389.55),
            CGPoint(x: 545.11, y: 386.53), CGPoint(x: 529.73, y: 382.68), CGPoint(x: 513.44, y: 379.75), CGPoint(x: 492.71, y: 377.6),
            CGPoint(x: 486.65, y: 376.33), CGPoint(x: 484.96, y: 375.28), CGPoint(x: 483.45, y: 373.13), CGPoint(x: 482.27, y: 366.99),
            CGPoint(x: 482.24, y: 292.87), CGPoint(x: 481.32, y: 277.3), CGPoint(x: 481.35, y: 186.7), CGPoint(x: 482.62, y: 180.65),
            CGPoint(x: 483.83, y: 179.11),
        ],
        [
            CGPoint(x: 794.86, y: 319.06), CGPoint(x: 797.6, y: 320.03), CGPoint(x: 802.64, y: 324.91), CGPoint(x: 816.58, y: 341.17),
            CGPoint(x: 830.56, y: 359.23), CGPoint(x: 839.93, y: 372.75), CGPoint(x: 852.99, y: 393.56), CGPoint(x: 867.95, y: 420.7),
            CGPoint(x: 878.0, y: 441.78), CGPoint(x: 883.92, y: 456.0), CGPoint(x: 893.96, y: 484.4), CGPoint(x: 899.83, y: 504.17),
            CGPoint(x: 905.41, y: 526.97), CGPoint(x: 909.63, y: 549.29), CGPoint(x: 912.89, y: 573.5), CGPoint(x: 915.23, y: 609.6),
            CGPoint(x: 915.21, y: 616.9), CGPoint(x: 914.48, y: 621.66), CGPoint(x: 913.19, y: 624.03), CGPoint(x: 911.03, y: 625.54),
            CGPoint(x: 904.71, y: 626.54), CGPoint(x: 737.18, y: 626.54), CGPoint(x: 732.26, y: 625.97), CGPoint(x: 729.67, y: 624.89),
            CGPoint(x: 727.95, y: 622.96), CGPoint(x: 726.93, y: 619.4), CGPoint(x: 725.26, y: 595.44), CGPoint(x: 720.49, y: 569.08),
            CGPoint(x: 714.54, y: 548.48), CGPoint(x: 710.96, y: 538.33), CGPoint(x: 702.05, y: 517.95), CGPoint(x: 689.93, y: 496.2),
            CGPoint(x: 678.54, y: 479.21), CGPoint(x: 670.17, y: 468.36), CGPoint(x: 662.47, y: 459.58), CGPoint(x: 660.96, y: 457.05),
            CGPoint(x: 660.8, y: 454.14), CGPoint(x: 662.58, y: 451.23), CGPoint(x: 690.96, y: 422.86), CGPoint(x: 698.28, y: 414.62),
            CGPoint(x: 772.43, y: 340.47), CGPoint(x: 791.19, y: 320.79), CGPoint(x: 793.02, y: 319.49),
        ],
        [
            CGPoint(x: 180.1, y: 53.89), CGPoint(x: 191.57, y: 53.51), CGPoint(x: 207.59, y: 54.88), CGPoint(x: 223.82, y: 57.87),
            CGPoint(x: 235.32, y: 61.02), CGPoint(x: 250.53, y: 66.86), CGPoint(x: 260.41, y: 71.63), CGPoint(x: 273.63, y: 79.46),
            CGPoint(x: 284.32, y: 87.08), CGPoint(x: 294.12, y: 95.59), CGPoint(x: 302.98, y: 105.04), CGPoint(x: 311.51, y: 115.73),
            CGPoint(x: 321.18, y: 130.78), CGPoint(x: 329.34, y: 147.34), CGPoint(x: 335.18, y: 164.38), CGPoint(x: 337.63, y: 174.59),
            CGPoint(x: 337.47, y: 177.98), CGPoint(x: 336.18, y: 180.73), CGPoint(x: 334.18, y: 182.34), CGPoint(x: 330.44, y: 184.09),
            CGPoint(x: 303.46, y: 193.73), CGPoint(x: 281.14, y: 203.45), CGPoint(x: 255.73, y: 216.48), CGPoint(x: 225.92, y: 234.22),
            CGPoint(x: 222.64, y: 234.98), CGPoint(x: 219.73, y: 233.9), CGPoint(x: 210.55, y: 221.27), CGPoint(x: 123.74, y: 89.29),
            CGPoint(x: 117.01, y: 78.68), CGPoint(x: 116.18, y: 76.61), CGPoint(x: 116.31, y: 74.21), CGPoint(x: 118.39, y: 71.82),
            CGPoint(x: 129.96, y: 66.0), CGPoint(x: 138.5, y: 62.64), CGPoint(x: 151.04, y: 58.71), CGPoint(x: 161.52, y: 56.36),
        ],
        [
            CGPoint(x: 99.19, y: 85.25), CGPoint(x: 101.13, y: 85.79), CGPoint(x: 102.5, y: 86.79), CGPoint(x: 105.65, y: 90.91),
            CGPoint(x: 195.36, y: 227.31), CGPoint(x: 205.0, y: 242.33), CGPoint(x: 205.86, y: 244.97), CGPoint(x: 205.4, y: 247.36),
            CGPoint(x: 204.11, y: 249.14), CGPoint(x: 178.67, y: 269.41), CGPoint(x: 152.23, y: 293.32), CGPoint(x: 138.04, y: 308.43),
            CGPoint(x: 125.98, y: 322.0), CGPoint(x: 119.03, y: 330.61), CGPoint(x: 117.12, y: 332.2), CGPoint(x: 114.62, y: 333.09),
            CGPoint(x: 111.28, y: 332.39), CGPoint(x: 104.06, y: 327.76), CGPoint(x: 96.17, y: 321.92), CGPoint(x: 87.23, y: 314.38),
            CGPoint(x: 81.28, y: 308.43), CGPoint(x: 71.86, y: 297.71), CGPoint(x: 62.36, y: 284.33), CGPoint(x: 53.31, y: 267.75),
            CGPoint(x: 50.51, y: 261.39), CGPoint(x: 45.69, y: 247.9), CGPoint(x: 41.09, y: 228.71), CGPoint(x: 39.71, y: 219.09),
            CGPoint(x: 39.2, y: 211.37), CGPoint(x: 39.63, y: 189.88), CGPoint(x: 41.95, y: 174.8), CGPoint(x: 46.71, y: 156.68),
            CGPoint(x: 54.28, y: 137.7), CGPoint(x: 63.16, y: 121.87), CGPoint(x: 73.74, y: 107.73), CGPoint(x: 88.15, y: 92.85),
            CGPoint(x: 93.48, y: 88.11), CGPoint(x: 96.09, y: 86.2),
        ],
        [
            CGPoint(x: 742.17, y: 53.89), CGPoint(x: 762.82, y: 53.48), CGPoint(x: 770.6, y: 53.94), CGPoint(x: 780.99, y: 55.45),
            CGPoint(x: 791.49, y: 57.76), CGPoint(x: 802.18, y: 60.81), CGPoint(x: 817.9, y: 67.05), CGPoint(x: 825.55, y: 71.31),
            CGPoint(x: 827.3, y: 73.49), CGPoint(x: 827.7, y: 75.56), CGPoint(x: 827.25, y: 77.8), CGPoint(x: 825.33, y: 81.21),
            CGPoint(x: 731.8, y: 226.61), CGPoint(x: 726.87, y: 233.42), CGPoint(x: 724.29, y: 234.66), CGPoint(x: 721.84, y: 234.2),
            CGPoint(x: 696.91, y: 219.17), CGPoint(x: 670.47, y: 205.34), CGPoint(x: 641.85, y: 192.76), CGPoint(x: 615.51, y: 183.39),
            CGPoint(x: 612.96, y: 182.29), CGPoint(x: 610.94, y: 180.65), CGPoint(x: 609.7, y: 178.49), CGPoint(x: 609.29, y: 176.53),
            CGPoint(x: 610.05, y: 169.85), CGPoint(x: 614.98, y: 152.81), CGPoint(x: 620.93, y: 138.62), CGPoint(x: 626.88, y: 127.17),
            CGPoint(x: 634.82, y: 114.98), CGPoint(x: 640.39, y: 107.73), CGPoint(x: 650.7, y: 96.08), CGPoint(x: 660.93, y: 87.08),
            CGPoint(x: 672.54, y: 78.55), CGPoint(x: 680.43, y: 73.62), CGPoint(x: 693.7, y: 66.76), CGPoint(x: 702.69, y: 62.93),
            CGPoint(x: 715.75, y: 58.6), CGPoint(x: 730.0, y: 55.45),
        ],
        [
            CGPoint(x: 844.48, y: 84.58), CGPoint(x: 848.0, y: 85.52), CGPoint(x: 853.55, y: 89.99), CGPoint(x: 863.05, y: 98.8),
            CGPoint(x: 871.62, y: 108.54), CGPoint(x: 877.19, y: 115.79), CGPoint(x: 883.03, y: 124.59), CGPoint(x: 891.89, y: 141.36),
            CGPoint(x: 896.93, y: 153.72), CGPoint(x: 901.04, y: 167.91), CGPoint(x: 903.14, y: 177.71), CGPoint(x: 904.63, y: 188.13),
            CGPoint(x: 905.14, y: 195.86), CGPoint(x: 905.14, y: 212.28), CGPoint(x: 904.63, y: 220.01), CGPoint(x: 903.14, y: 230.43),
            CGPoint(x: 901.04, y: 240.23), CGPoint(x: 898.54, y: 248.71), CGPoint(x: 891.94, y: 265.91), CGPoint(x: 887.07, y: 275.69),
            CGPoint(x: 881.98, y: 284.33), CGPoint(x: 871.51, y: 298.57), CGPoint(x: 860.71, y: 310.66), CGPoint(x: 844.75, y: 323.99),
            CGPoint(x: 835.4, y: 330.21), CGPoint(x: 831.5, y: 331.21), CGPoint(x: 829.43, y: 330.64), CGPoint(x: 827.08, y: 328.84),
            CGPoint(x: 807.21, y: 305.68), CGPoint(x: 785.7, y: 284.17), CGPoint(x: 761.2, y: 262.9), CGPoint(x: 742.62, y: 248.52),
            CGPoint(x: 740.79, y: 246.42), CGPoint(x: 740.28, y: 244.56), CGPoint(x: 741.49, y: 240.88), CGPoint(x: 838.69, y: 89.99),
            CGPoint(x: 841.78, y: 85.93),
        ],
    ]

    /// the pad legends, in the same index order
    static let padLabels: [String] = [
        "SCREEN ADV", "CURSOR ADV", "REVERSE", "SOUND ADVANCE", "HEAR SOUND",
        "VALUE ADV", "DEFAULT", "SAVE", "DUPLICATE", "RECALL"
    ]

    static let anchors: [CGPoint] = [
        CGPoint(x: 371.3, y: 528.4),
        CGPoint(x: 579.7, y: 527.9),
        CGPoint(x: 152.1, y: 496.5),
        CGPoint(x: 338.8, y: 303.0),
        CGPoint(x: 608.4, y: 302.1),
        CGPoint(x: 797.2, y: 495.6),
        CGPoint(x: 230.3, y: 134.1),
        CGPoint(x: 109.9, y: 215.1),
        CGPoint(x: 715.3, y: 133.5),
        CGPoint(x: 835.3, y: 213.9),
    ]
}
