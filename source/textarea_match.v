// textarea_match.v
// A string matcher, used for TextArea.
// Ex:
//  	Input : 'mut str := test'
//  	Keys  : ['mut', ':=']
//  	Output: ['mut', ' str', ':=', ' test']
module iui

import gg

pub const keys = ['fn', 'mut', '// ', '\t', "'", '(', ')', ' as ', '/*', '*/']

pub const numbers = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'if', 'else', 'for']

pub const blue_keys = ['fn', 'module', 'import', 'interface', 'map', 'assert', 'sizeof', 'typeof',
	'mut', '[', ']']

pub const purp_keys = ' int,i8,i16,i64,i128,u8,u16,u32,u64,u128,f32,f64, bool, byte,byteptr,charptr, voidptr,string,ustring, rune,(,)'.split(',')

pub const red_keys = '||,&&,&,=,:=,==,<=,>=,>,<,!'.split(',')

pub const colors = 'blue,red,green,yellow,orange,purple,black,gray,pink,white'.split(',')

fn is_enter(key gg.KeyCode) bool {
	return key == .enter || key == .kp_enter
}

pub fn get_line_height(ctx &GraphicsContext) int {
	return ctx.line_height + 2
}

pub fn make_match(in_col string, keys []string) []string {
	mut res := []string{}
	mut pos := 0

	for {
		indxx, keyy := get_nearest_match(keys, in_col, pos)
		if indxx == -1 {
			break
		}
		
		if indxx > pos || pos == 0 {
			res << in_col[pos .. indxx]
		}
		
		res << in_col[indxx..(indxx+keyy.len)]

		pos = indxx + keyy.len
	}
	
	if pos < in_col.len {
		res << in_col[pos..]
	}
	return if res.len == 0 { [in_col] } else { res }
}

pub fn get_nearest_match(keys []string, input string, start int) (int, string) {
	mut low_idx := input.len
	mut low_key := ''

	for key in keys {
		if idx := input.index_after(key, start) {
			if idx < low_idx {
				low_idx = idx
				low_key = key
				if low_idx == start {
					break
				}
			}
		}
	}

	return if low_key == '' { -1, '' } else { low_idx, low_key }
}