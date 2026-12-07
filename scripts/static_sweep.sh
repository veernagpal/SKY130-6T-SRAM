#!/bin/bash

OUT=static_results_27
mkdir -p "$OUT"

CSV="$OUT/metrics.csv"

echo "PU,PD,AX,HSNM_V,RSNM_V,WTP_V" > "$CSV"

# Check that the extracted bitcell exists
if [ ! -f bitcell_core.inc ]; then
    echo "ERROR: bitcell_core.inc not found"
    exit 1
fi

# ==========================================
# Generate and simulate a DC testbench
# ==========================================

run_dc()
{
    local mode=$1
    local wl=$2
    local dir=$3

    local sources
    local sweep

    case "$mode" in

        curve1)
            sources="VTEST qb 0 0"
            sweep=".dc VTEST 0 1.8 0.001"
            ;;

        curve2)
            sources="VTEST q 0 0"
            sweep=".dc VTEST 0 1.8 0.001"
            ;;

        wtp)
            sources=".nodeset V(q)=1.8 V(qb)=0"
            sweep=".dc VBL 1.8 0 -0.001"
            ;;

    esac

    cat > "$dir/$mode.spice" <<EOF
6T SRAM static characterisation

.lib /home/veer/.ciel/sky130A/libs.tech/ngspice/sky130.lib.spice tt

.param WPU=$pu
.param WPD=$pd
.param WAX=$ax

.include bitcell_core.inc

VDD net1 0 1.8
VBL bl 0 1.8
VBLB blb 0 1.8
VWL wl 0 $wl

$sources
$sweep

.control
set wr_singlescale
set numdgt=15
run
wrdata $dir/$mode.dat v(q) v(qb)
quit
.endc

.end
EOF

    rm -f "$dir/$mode.dat"

    ngspice -b "$dir/$mode.spice" \
        > "$dir/$mode.log" 2>&1

    test -s "$dir/$mode.dat"
}

# ==========================================
# Calculate SNM from two independent VTCs
# ==========================================

calculate_snm()
{
    awk '
    function abs(x) {
        return x < 0 ? -x : x
    }

    function min(a,b) {
        return a < b ? a : b
    }

    function max(a,b) {
        return a > b ? a : b
    }

    function finish_lobe() {
        if (bounded && peak > 0.00001) {
            lobes++
            margin[lobes] = peak/sqrt(2)
            polarity[lobes] = sign
        }
    }

    function examine(d, s) {

        s = (d > eps) ? 1 : \
            ((d < -eps) ? -1 : 0)

        if (s == 0) {
            if (sign != 0)
                finish_lobe()

            sign = 0
            peak = 0
            bounded = 1
            return
        }

        if (sign == 0) {
            sign = s
            peak = abs(d)
            return
        }

        if (s != sign) {
            finish_lobe()
            bounded = 1
            sign = s
            peak = abs(d)
            return
        }

        peak = max(peak,abs(d))
    }

    BEGIN {
        root2 = sqrt(2)
        eps = 0.000001
    }

    NF == 3 {

        # Rotate both VTCs by 45 degrees
        u = ($3-$2)/root2
        v = ($3+$2)/root2

        if (FILENAME == ARGV[1]) {
            n++
            x1[n] = u
            y1[n] = v
        } else {
            m++
            x2[m] = u
            y2[m] = v
        }
    }

    END {

        if (n != 1801 || m != 1801) {
            print "NA"
            exit
        }

        # Curve 2 has descending rotated coordinates.
        # Reverse it so both curves are ascending.

        for (i=1; i<=m/2; i++) {

            j=m+1-i

            t=x2[i]
            x2[i]=x2[j]
            x2[j]=t

            t=y2[i]
            y2[i]=y2[j]
            y2[j]=t
        }

        # Verify monotonic coordinates
        for (i=2; i<=n; i++) {
            if (x1[i]<=x1[i-1]) {
                print "NA"
                exit
            }
        }

        for (i=2; i<=m; i++) {
            if (x2[i]<=x2[i-1]) {
                print "NA"
                exit
            }
        }

        # Use ONLY the common valid range
        lo=max(x1[1],x2[1])
        hi=min(x1[n],x2[m])

        if (hi<=lo) {
            print "NA"
            exit
        }

        i=1
        j=1
        x=lo

        # Evaluate both piecewise-linear curves
        # at their merged coordinate breakpoints

        while (1) {

            while (i<n-1 && x>x1[i+1])
                i++

            while (j<m-1 && x>x2[j+1])
                j++

            a=y1[i]+(x-x1[i]) * \
              (y1[i+1]-y1[i])/(x1[i+1]-x1[i])

            b=y2[j]+(x-x2[j]) * \
              (y2[j+1]-y2[j])/(x2[j+1]-x2[j])

            examine(a-b)

            if (x>=hi)
                break

            if (i<n-1 && x>=x1[i+1])
                i++

            if (j<m-1 && x>=x2[j+1])
                j++

            nextx=min(hi,min(x1[i+1],x2[j+1]))

            if (nextx<=x) {
                print "NA"
                exit
            }

            x=nextx
        }

        # Require two valid opposing butterfly lobes
        if (lobes!=2 || polarity[1]==polarity[2]) {
            print "NA"
            exit
        }

        snm=min(margin[1],margin[2])

        # Physical sanity check
        if (snm<=0 || snm>0.900001) {
            print "NA"
            exit
        }

        printf "%.9f\n",snm
    }
    ' "$1" "$2"
}

# ==========================================
# Hold and read SNM
# ==========================================

run_snm()
{
    local wl=$1
    local dir=$2

    mkdir -p "$dir"

    if ! run_dc curve1 "$wl" "$dir"; then
        echo "NA"
        return
    fi

    if ! run_dc curve2 "$wl" "$dir"; then
        echo "NA"
        return
    fi

    calculate_snm \
        "$dir/curve1.dat" \
        "$dir/curve2.dat"
}

# ==========================================
# Write trip point
# ==========================================

run_wtp()
{
    local dir=$1

    mkdir -p "$dir"

    if ! run_dc wtp 1.8 "$dir"; then
        echo "NA"
        return
    fi

    awk '
    NF == 3 {

        x=$1
        d=$2-$3

        if (n==0)
            initial=d

        if (n>0 && prev>0 && d<=0) {

            crossings++

            trip=px+(0-prev)*(x-px)/(d-prev)
        }

        px=x
        prev=d
        final=d
        n++
    }

    END {

        if (n!=1801 || initial<=0 || final>=0 ||
            crossings!=1 || trip<0 || trip>1.8) {

            print "NA"

        } else {

            printf "%.9f\n",trip
        }
    }
    ' "$dir/wtp.dat"
}

# ==========================================
# Main 27-point sizing sweep
# ==========================================

count=0

for pu in 2 1 2.5
do
    for pd in 1 0.5 1.5
    do
        for ax in 0.667 0.42 1
        do
            count=$((count+1))

            dir="$OUT/PU_${pu}_PD_${pd}_AX_${ax}"

            mkdir -p "$dir"

            echo "================================"
            echo "[$count/27] PU=$pu PD=$pd AX=$ax"

            echo "Calculating HSNM..."
            hsnm=$(run_snm 0 "$dir/hold")

            echo "Calculating RSNM..."
            rsnm=$(run_snm 1.8 "$dir/read")

            echo "Calculating WTP..."
            wtp=$(run_wtp "$dir/write")

            hsnm=${hsnm:-NA}
            rsnm=${rsnm:-NA}
            wtp=${wtp:-NA}

            echo "HSNM=$hsnm RSNM=$rsnm WTP=$wtp"

            echo "$pu,$pd,$ax,$hsnm,$rsnm,$wtp" \
                >> "$CSV"

            if [ "$count" -eq 1 ]; then

                if ! awk -v h="$hsnm" \
                         -v r="$rsnm" \
                         -v w="$wtp" '
                    function abs(x) {
                        return x<0 ? -x : x
                    }
                    BEGIN {
                        exit !(abs(h-0.7172534)<0.005 &&
                               abs(r-0.3944933)<0.005 &&
                               abs(w-0.4416166)<0.005)
                    }
                '; then

                    echo "BASELINE VALIDATION FAILED"
                    echo "Check saved curves and logs."
                    exit 1

                fi

                echo "BASELINE VALIDATION PASSED"
            fi

            echo ""
        done
    done
done

echo "================================"
echo "SWEEP COMPLETED"
echo "Results saved to $CSV"
