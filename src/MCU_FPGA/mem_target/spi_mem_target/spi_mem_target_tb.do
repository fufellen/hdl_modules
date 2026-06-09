# для запуска скрипта из консоли MS
# do C:/workspace/verilog/src/MCU_FPGA/mem_target/spi_mem_target/spi_mem_target_tb.do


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

puts "path_file_tb:"
set path_file_tb [file join $script_dir spi_mem_target_tb.sv]
# Имя модуля = имя файла без расширения
set module_name_tb [file rootname [file tail $path_file_tb]]

# Для того, чтобы MS не брал уже готовые скомпиллированные модули (по-умолчанию)
# Полностью удаляет библиотеку work
# Пересоздаёт work после удаления
# Привязывает work к ModelSim

#transcript on # like "echo"

vlog $path_file_tb

# в конце стоит модуль top-в тб
vsim -wlf [file join $::sim_dir vsim.wlf] -t 1ns -voptargs="+acc" +timescale+1ns/1ps $module_name_tb

# добавление эпюр на экран
###########################################################################################

add wave -position insertpoint sim:/spi_mem_target_tb/clk

# add wave -position insertpoint sim:/spi_mem_target_tb/*
# add wave -position insertpoint sim:/spi_mem_target_tb/mb_if/*
add wave -position insertpoint sim:/spi_mem_target_tb/if_spi/*

add wave -position insertpoint sim:/spi_mem_target_tb/obj_spi_mem_target/if_spi_sl_oh/*

# add wave -position insertpoint sim:/spi_mem_target_tb/obj_spi_mem_target/*
add wave -position insertpoint sim:/spi_mem_target_tb/obj_spi_mem_target/obj_mem_target/r_SM_Main
add wave -position insertpoint sim:/spi_mem_target_tb/obj_spi_mem_target/obj_mem_target/mem
add wave -position insertpoint sim:/spi_mem_target_tb/obj_spi_mem_target/obj_mem_target/*

###########################################################################################
#configure wave -timelineunits us

# уменьшить путь у сигналов до сути
config wave -signalnamewidth 1

#установить radix (формат отображения) на десятичную (decimal)
# radix Unsigned
radix HEXADECIMAL
# radix Decimal

# запуск симуляции
# run 500000
# run 250
run 1850
# run -all

# wave zoom range 148000 170000
wave zoom full