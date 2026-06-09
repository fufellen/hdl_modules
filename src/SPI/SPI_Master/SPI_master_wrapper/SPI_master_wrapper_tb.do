# для запуска скрипта из консоли MS
# do C:/workspace/verilog/src/SPI/SPI_Master/SPI_master_wrapper/SPI_master_wrapper_tb.do

# Для того, чтобы MS не брал уже готовые скомпиллированные модули (по-умолчанию)
# Полностью удаляет библиотеку work
# Пересоздаёт work после удаления
# Привязывает work к ModelSim


#transcript on # like "echo"


catch {quit -sim}
transcript off
set script_file [info script]
if {[file extension $script_file] ne ".do"} {
    set script_file ""
    for {set frame_idx [info frame]} {$frame_idx >= 0} {incr frame_idx -1} {
        if {[catch {set frame_cmd [dict get [info frame $frame_idx] cmd]}]} {
            continue
        }
        if {[llength $frame_cmd] >= 2 && [lindex $frame_cmd 0] eq "do"} {
            set script_file [lindex $frame_cmd 1]
            break
        }
    }
}
if {$script_file eq ""} {
    error "Cannot determine current .do file path"
}
set script_dir [file normalize [file dirname $script_file]]
unset script_file
catch {unset frame_idx}
catch {unset frame_cmd}
set common_do [file normalize [file join $script_dir "../../../MS_common/modelsim_common.do"]]
do $common_do
init_tb $script_dir

vlog [file join $script_dir SPI_master_wrapper_tb.sv]


# в конце стоит модуль top-в тб
# vsim -t 1ns -voptargs=\"+acc\" work.static_udp_rmii

vsim -wlf [file join $::sim_dir vsim.wlf] -t 1ns -voptargs="+acc" +timescale+1ns/1ps work.SPI_master_wrapper_tb

# vsim -notimescale work.top_module

# добавление эпюр на экран
###########################################################################################

add wave -position insertpoint sim:/SPI_master_wrapper_tb/*
add wave -position insertpoint sim:/SPI_master_wrapper_tb/o_interface_SPI/*
# add wave -position insertpoint sim:/SPI_master_wrapper_tb/o_SPI_master_wrapper/o_interface_SPI_Master_overhead/*

# add wave -position insertpoint sim:/SPI_master_wrapper_tb/o_SPI_master_wrapper/o_SPI_Master_overhead/o_SPI_Master_With_Single_CS/*
add wave -position insertpoint sim:/SPI_master_wrapper_tb/o_SPI_master_wrapper/o_SPI_Master_overhead/o_SPI_Master_With_Single_CS/o_SPI_Master/*

###########################################################################################
#configure wave -timelineunits us

# уменьшить путь у сигналов до сути
config wave -signalnamewidth 1

#установить radix (формат отображения) на десятичную (decimal)
# radix Unsigned
radix HEXADECIMAL
# radix Decimal

# запуск симуляции
run 1600
# run 210
#run -all

wave zoom range 0 210
# wave zoom full