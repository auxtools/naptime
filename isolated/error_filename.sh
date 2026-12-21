awk 'BEGIN {
    for (c=0; c<330; c++) {
        printf "/proc/nt_str_chunk_%d()\n    return list(", c
        for (j=0; j<200; j++) {
            idx = c * 200 + j
            printf "%s\"str_2134168_%d\"", (j ? "," : ""), idx
        }
        printf ")\n"
    }
}' > error_filename_filler.dm
