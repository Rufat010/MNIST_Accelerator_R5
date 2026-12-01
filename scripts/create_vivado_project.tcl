# Run: vivado -mode batch -source scripts/create_vivado_project.tcl
# Optional first Tcl argument: part override. Never overwrites an existing project.
set root [file normalize [file join [file dirname [info script]] ..]]
set part xc7z020clg484-1
if {$argc > 0} { set part [lindex $argv 0] }
set project_dir [file join $root vivado_r5]
if {[file exists $project_dir]} { error "Project directory already exists: $project_dir" }
create_project mnist_r5 $project_dir -part $part
add_files [glob [file join $root sources_1 new *.vhd]]
add_files [glob [file join $root sources_1 imports fpga_export *.mem]]
add_files [glob [file join $root sources_1 imports sim_data *.mem]]
add_files -fileset constrs_1 [file join $root constrs_1 new mnist_accelerator.xdc]
add_files -fileset sim_1 [file join $root sim_1 new r5_probe_pkg.vhd]
add_files -fileset sim_1 [file join $root sim_1 new top_tb.vhd]
set_property file_type {VHDL 2008} [get_files *.vhd]
set_property top top [get_filesets sources_1]
set_property top top_tb [get_filesets sim_1]
set_property generic {NUM_IMAGES=256 DEBOUNCE_BITS=4 CORE_TIMEOUT=30000} [get_filesets sim_1]
# Preserve top's default DEBOUNCE_BITS=20 for synthesis/board operation.
set_property xsim.simulate.runtime {all} [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
# The original ROM paths are relative to ../imports. Stage that exact layout
# for standard project-mode synthesis, implementation, and XSim work folders.
foreach parent [list [file join $project_dir mnist_r5.runs] \
                     [file join $project_dir mnist_r5.sim sim_1 behav]] {
    file mkdir $parent
    file copy [file join $root sources_1 imports] [file join $parent imports]
}
set simdir [file join $project_dir mnist_r5.sim sim_1 sim_1]
file mkdir [file join $simdir golden]
foreach f [glob [file join $root sim_1 golden *]] {
    file copy $f [file join $simdir golden]
}
puts "Created $project_dir/mnist_r5.xpr"
puts "Project flow is provided for Vivado rerun; it has not been executed on this Mac."
close_project
